import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/models.dart';
import '../../sources/providers.dart';
import '../../sources/source_adapter.dart';
import '../../sources/source_error.dart';
import '../../sources/source_manager.dart';

enum ExploreSort { popular, latest }

typedef ExploreQuery = ({String query, ExploreSort sort});

class ExploreQueryController extends Notifier<ExploreQuery> {
  @override
  ExploreQuery build() => (query: '', sort: ExploreSort.popular);

  void setQuery(String value) =>
      state = (query: value.trim(), sort: state.sort);

  void setSort(ExploreSort value) =>
      state = (query: state.query, sort: value);
}

final exploreQueryProvider =
    NotifierProvider<ExploreQueryController, ExploreQuery>(
  ExploreQueryController.new,
);

/// Hasil satu sumber. Kegagalan satu sumber tidak mengenai yang lain.
class SourceFeed {
  const SourceFeed({
    this.pages = const [],
    this.hasNext = false,
    this.loading = false,
    this.error,
  });

  final List<List<ComicSummary>> pages;
  final bool hasNext;
  final bool loading;
  final SourceError? error;
}

typedef ExploreItem = ({ComicSummary comic, ComicSourceAdapter source});

class ExploreState {
  const ExploreState({
    this.ready = false,
    this.sources = const [],
    this.feeds = const {},
  });

  /// False selama daftar sumber terpasang masih dibaca dari HP.
  final bool ready;
  final List<ComicSourceAdapter> sources;
  final Map<String, SourceFeed> feeds;

  List<ComicSourceAdapter> _selected(String? sourceId) => [
        for (final s in sources)
          if (sourceId == null || s.id == sourceId) s,
      ];

  /// Diselang-seling antar sumber, halaman demi halaman, tanpa digabung.
  List<ExploreItem> items(String? sourceId) {
    final selected = _selected(sourceId);
    final result = <ExploreItem>[];
    for (var page = 0;; page++) {
      final lists = [
        for (final s in selected)
          if (page < (feeds[s.id]?.pages.length ?? 0))
            (source: s, items: feeds[s.id]!.pages[page]),
      ];
      if (lists.isEmpty) return result;
      for (var i = 0; lists.any((l) => i < l.items.length); i++) {
        for (final l in lists) {
          if (i < l.items.length) {
            result.add((comic: l.items[i], source: l.source));
          }
        }
      }
    }
  }

  bool loading(String? sourceId) =>
      _selected(sourceId).any((s) => feeds[s.id]?.loading ?? false);

  bool hasNext(String? sourceId) => _selected(sourceId).any((s) {
        final feed = feeds[s.id];
        return feed != null && feed.hasNext && feed.error == null;
      });

  List<({ComicSourceAdapter source, SourceError error})> failures(
    String? sourceId,
  ) =>
      [
        for (final s in _selected(sourceId))
          if (feeds[s.id]?.error != null)
            (source: s, error: feeds[s.id]!.error!),
      ];
}

class ExploreController extends Notifier<ExploreState> {
  /// Diganti tiap muat ulang supaya jawaban lama dibuang.
  Object _token = Object();

  @override
  ExploreState build() {
    final installed = ref.watch(installedSourcesProvider);
    final disabled = ref.watch(disabledSourceIdsProvider);
    final sources = ref.watch(activeAdaptersProvider);
    ref.watch(exploreQueryProvider);
    _token = Object();
    final ready = (installed.hasValue || installed.hasError) &&
        (disabled.hasValue || disabled.hasError);
    if (!ready) return const ExploreState();
    for (final source in sources) {
      unawaited(_fetch(source, 1));
    }
    return _initial(sources);
  }

  ExploreState _initial(List<ComicSourceAdapter> sources) => ExploreState(
        ready: true,
        sources: sources,
        feeds: {
          for (final s in sources) s.id: const SourceFeed(loading: true),
        },
      );

  Future<void> refresh() async {
    if (!state.ready) return;
    _token = Object();
    final sources = state.sources;
    state = _initial(sources);
    await Future.wait([for (final s in sources) _fetch(s, 1)]);
  }

  void loadMore(String? sourceId) {
    for (final source in state.sources) {
      if (sourceId != null && source.id != sourceId) continue;
      final feed = state.feeds[source.id];
      if (feed == null ||
          feed.loading ||
          !feed.hasNext ||
          feed.error != null) {
        continue;
      }
      _markLoading(source.id, feed);
      unawaited(_fetch(source, feed.pages.length + 1));
    }
  }

  /// Ulangi halaman yang gagal saja.
  void retry(ComicSourceAdapter source) {
    final feed = state.feeds[source.id];
    if (feed == null || feed.loading) return;
    _markLoading(source.id, feed);
    unawaited(_fetch(source, feed.pages.length + 1));
  }

  void _markLoading(String id, SourceFeed feed) => _put(
        id,
        SourceFeed(pages: feed.pages, hasNext: feed.hasNext, loading: true),
      );

  void _put(String id, SourceFeed feed) {
    state = ExploreState(
      ready: true,
      sources: state.sources,
      feeds: {...state.feeds, id: feed},
    );
  }

  Future<void> _fetch(ComicSourceAdapter source, int page) async {
    final token = _token;
    final current = ref;
    final query = current.read(exploreQueryProvider);
    // Jangan ubah state selagi `build` masih berjalan.
    await Future<void>.value();
    ComicList? list;
    SourceError? error;
    try {
      list = await _request(source, query, page).timeout(kSourceSearchTimeout);
    } on TimeoutException {
      error = const NetworkError('Sumber terlalu lama menjawab.');
    } on SourceError catch (e) {
      error = e;
    } on Object {
      error = const NetworkError();
    }
    if (!current.mounted || token != _token) return;
    final old = state.feeds[source.id] ?? const SourceFeed();
    if (list == null) {
      _put(
        source.id,
        SourceFeed(pages: old.pages, hasNext: old.hasNext, error: error),
      );
      return;
    }
    final seen = {
      for (final p in old.pages)
        for (final c in p) c.slug,
    };
    final fresh = [
      for (final c in list.items)
        if (seen.add(c.slug)) c,
    ];
    _put(
      source.id,
      SourceFeed(
        pages: [...old.pages, fresh],
        // Halaman tanpa komik baru dianggap akhir daftar.
        hasNext: list.hasNext && fresh.isNotEmpty,
      ),
    );
  }

  Future<ComicList> _request(
    ComicSourceAdapter source,
    ExploreQuery query,
    int page,
  ) async {
    if (query.query.isNotEmpty) {
      return source.searchComics(query.query, page: page);
    }
    final popular = query.sort == ExploreSort.popular;
    try {
      return popular
          ? await source.getPopular(page: page)
          : await source.getLatestUpdates(page: page);
    } on UnsupportedSourceError {
      // Sumber hanya punya salah satu daftar.
      return popular
          ? await source.getLatestUpdates(page: page)
          : await source.getPopular(page: page);
    }
  }
}

final exploreProvider =
    NotifierProvider<ExploreController, ExploreState>(ExploreController.new);

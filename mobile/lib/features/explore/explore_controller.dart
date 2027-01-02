import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/adapters/mangadex_adapter.dart';
import '../../sources/models.dart';
import '../../sources/providers.dart';
import '../../sources/source_adapter.dart';
import '../../sources/source_error.dart';
import '../../sources/source_manager.dart';

enum ExploreSort { popular, latest, rating, title }

/// Daftar 25 genre standar Explore, sama persis dengan versi web.
const kExploreGenres = <String>[
  'Action',
  'Adventure',
  "Boys' Love",
  'Comedy',
  'Crime',
  'Drama',
  'Fantasy',
  "Girls' Love",
  'Historical',
  'Horror',
  'Isekai',
  'Magical Girls',
  'Mecha',
  'Medical',
  'Mystery',
  'Philosophical',
  'Psychological',
  'Romance',
  'Sci-Fi',
  'Slice of Life',
  'Sports',
  'Superhero',
  'Thriller',
  'Tragedy',
  'Wuxia',
];

const _unset = Object();

class ExploreQuery {
  const ExploreQuery({
    this.query = '',
    this.sort = ExploreSort.popular,
    this.type,
    this.status,
    this.language,
    this.selectedGenres = const [],
    this.activeSourceIds = const [],
  });

  final String query;
  final ExploreSort sort;

  /// `manga`, `manhwa`, atau `manhua`; null = Semua.
  final String? type;

  /// `ongoing` atau `completed`; null = Semua.
  final String? status;

  /// `id` atau `en`; null = Semua.
  final String? language;

  /// Multi-select genre dari [kExploreGenres].
  final List<String> selectedGenres;

  /// Kosong = Semua sumber aktif.
  final List<String> activeSourceIds;

  int get activeFilterCount =>
      selectedGenres.length +
      (type != null ? 1 : 0) +
      (status != null ? 1 : 0) +
      (language != null ? 1 : 0) +
      activeSourceIds.length;

  bool get hasActiveFilters => activeFilterCount > 0;

  ComicFilter toComicFilter() => ComicFilter(
        query: query,
        type: type,
        status: status,
        language: language,
        genres: selectedGenres,
      );

  ExploreQuery copyWith({
    String? query,
    ExploreSort? sort,
    Object? type = _unset,
    Object? status = _unset,
    Object? language = _unset,
    List<String>? selectedGenres,
    List<String>? activeSourceIds,
  }) =>
      ExploreQuery(
        query: query ?? this.query,
        sort: sort ?? this.sort,
        type: identical(type, _unset) ? this.type : type as String?,
        status: identical(status, _unset) ? this.status : status as String?,
        language:
            identical(language, _unset) ? this.language : language as String?,
        selectedGenres: selectedGenres ?? this.selectedGenres,
        activeSourceIds: activeSourceIds ?? this.activeSourceIds,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExploreQuery &&
          other.query == query &&
          other.sort == sort &&
          other.type == type &&
          other.status == status &&
          other.language == language &&
          listEquals(other.selectedGenres, selectedGenres) &&
          listEquals(other.activeSourceIds, activeSourceIds);

  @override
  int get hashCode => Object.hash(
        query,
        sort,
        type,
        status,
        language,
        Object.hashAll(selectedGenres),
        Object.hashAll(activeSourceIds),
      );
}

class ExploreQueryController extends Notifier<ExploreQuery> {
  @override
  ExploreQuery build() => const ExploreQuery();

  void setQuery(String value) => state = state.copyWith(query: value.trim());

  void setSort(ExploreSort value) => state = state.copyWith(sort: value);

  void applyFilter({
    required ExploreSort sort,
    required String? type,
    required String? status,
    required String? language,
    required List<String> selectedGenres,
    required List<String> activeSourceIds,
  }) {
    state = ExploreQuery(
      query: state.query,
      sort: sort,
      type: type,
      status: status,
      language: language,
      selectedGenres: List.unmodifiable(selectedGenres),
      activeSourceIds: List.unmodifiable(activeSourceIds),
    );
  }

  void resetFilters() {
    state = ExploreQuery(query: state.query);
  }
}

final exploreQueryProvider =
    NotifierProvider<ExploreQueryController, ExploreQuery>(
  ExploreQueryController.new,
);

final _langSplit = RegExp(r'[/,\s]+');

/// Penyaring client-side aman untuk sumber non-MangaDex berdasarkan metadata
/// yang tersedia pada item. Metadata yang kosong tidak menggugurkan item.
List<ComicSummary> applyClientSideFilter(
  List<ComicSummary> items, {
  required ComicFilter filter,
  String? sourceLanguage,
  ExploreSort sort = ExploreSort.popular,
}) {
  final targetType = filter.type?.trim().toLowerCase();
  final targetStatus = filter.status?.trim().toLowerCase();
  final targetLang = filter.language?.trim().toLowerCase();
  final targetGenres = [
    for (final g in filter.genres)
      if (g.trim().isNotEmpty) g.trim().toLowerCase(),
  ];

  final sourceLangTokens = (targetLang != null &&
          sourceLanguage != null &&
          sourceLanguage.trim().isNotEmpty)
      ? sourceLanguage
          .toLowerCase()
          .split(_langSplit)
          .where((t) => t.isNotEmpty)
          .toSet()
      : const <String>{};

  final result = <ComicSummary>[];
  for (final item in items) {
    if (targetType != null &&
        item.type != null &&
        item.type!.trim().isNotEmpty &&
        item.type!.trim().toLowerCase() != targetType) {
      continue;
    }
    if (targetStatus != null &&
        item.status != null &&
        item.status!.trim().isNotEmpty &&
        item.status!.trim().toLowerCase() != targetStatus) {
      continue;
    }
    if (targetLang != null) {
      if (item.languages.isNotEmpty) {
        final hasLang =
            item.languages.any((l) => l.trim().toLowerCase() == targetLang);
        if (!hasLang) continue;
      } else if (sourceLangTokens.isNotEmpty &&
          !sourceLangTokens.contains(targetLang)) {
        continue;
      }
    }
    if (targetGenres.isNotEmpty && item.genres.isNotEmpty) {
      final itemGenres = {
        for (final g in item.genres) g.trim().toLowerCase(),
      };
      if (!targetGenres.every(itemGenres.contains)) continue;
    }
    result.add(item);
  }

  if (sort == ExploreSort.title) {
    result.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
  }

  return result;
}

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
    this.allowedSourceIds = const [],
    this.feeds = const {},
  });

  /// False selama daftar sumber terpasang masih dibaca dari HP.
  final bool ready;

  /// Seluruh sumber aktif dari SourceManager.
  final List<ComicSourceAdapter> sources;

  /// Kosong = semua [sources]; terisi = hanya ID ini yang ditampilkan/dimuat.
  final List<String> allowedSourceIds;

  final Map<String, SourceFeed> feeds;

  /// Daftar sumber setelah menerapkan filter sumber dari modal Filter.
  List<ComicSourceAdapter> get filteredSources => allowedSourceIds.isEmpty
      ? sources
      : [
          for (final s in sources)
            if (allowedSourceIds.contains(s.id)) s,
        ];

  List<ComicSourceAdapter> _selected(String? sourceId) {
    final base = filteredSources;
    if (sourceId == null) return base;
    return [
      for (final s in base)
        if (s.id == sourceId) s,
    ];
  }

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
    final query = ref.watch(exploreQueryProvider);
    _token = Object();
    final ready = (installed.hasValue || installed.hasError) &&
        (disabled.hasValue || disabled.hasError);
    if (!ready) return const ExploreState();
    final allowed = query.activeSourceIds;
    final targetSources = allowed.isEmpty
        ? sources
        : [
            for (final s in sources)
              if (allowed.contains(s.id)) s,
          ];
    for (final source in targetSources) {
      unawaited(_fetch(source, 1));
    }
    return _initial(sources, allowed, targetSources);
  }

  ExploreState _initial(
    List<ComicSourceAdapter> allSources,
    List<String> allowedSourceIds,
    List<ComicSourceAdapter> targetSources,
  ) =>
      ExploreState(
        ready: true,
        sources: allSources,
        allowedSourceIds: allowedSourceIds,
        feeds: {
          for (final s in targetSources) s.id: const SourceFeed(loading: true),
        },
      );

  Future<void> refresh() async {
    if (!state.ready) return;
    _token = Object();
    final allSources = state.sources;
    final allowed = state.allowedSourceIds;
    final targetSources = state.filteredSources;
    state = _initial(allSources, allowed, targetSources);
    await Future.wait([for (final s in targetSources) _fetch(s, 1)]);
  }

  void loadMore(String? sourceId) {
    final selected = sourceId == null
        ? state.filteredSources
        : [
            for (final s in state.filteredSources)
              if (s.id == sourceId) s,
          ];
    for (final source in selected) {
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
      allowedSourceIds: state.allowedSourceIds,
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
    final filter = query.toComicFilter();
    if (source is MangaDexAdapter) {
      final (orderKey, orderDir) = query.query.isNotEmpty
          ? ('order[relevance]', 'desc')
          : switch (query.sort) {
              ExploreSort.popular => ('order[followedCount]', 'desc'),
              ExploreSort.latest => ('order[latestUploadedChapter]', 'desc'),
              ExploreSort.rating => ('order[rating]', 'desc'),
              ExploreSort.title => ('order[title]', 'asc'),
            };
      return source.getFilteredComics(
        filter,
        orderKey: orderKey,
        orderDir: orderDir,
        page: page,
      );
    }

    final ComicList raw;
    if (query.query.isNotEmpty) {
      raw = await source.searchComics(query.query, page: page);
    } else {
      final latest = query.sort == ExploreSort.latest;
      try {
        raw = latest
            ? await source.getLatestUpdates(page: page)
            : await source.getPopular(page: page);
      } on UnsupportedSourceError {
        // Sumber hanya punya salah satu daftar.
        raw = latest
            ? await source.getPopular(page: page)
            : await source.getLatestUpdates(page: page);
      }
    }

    // Hindari membaca `source.language` bila tidak diperlukan (menjaga kompatibilitas fake test).
    final sourceLanguage = filter.language != null ? source.language : null;
    final filtered = applyClientSideFilter(
      raw.items,
      filter: filter,
      sourceLanguage: sourceLanguage,
      sort: query.sort,
    );
    return ComicList(items: filtered, hasNext: raw.hasNext);
  }
}

final exploreProvider =
    NotifierProvider<ExploreController, ExploreState>(ExploreController.new);

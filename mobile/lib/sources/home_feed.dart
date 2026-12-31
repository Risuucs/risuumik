import 'dart:async';

import 'models.dart';
import 'source_adapter.dart';
import 'source_error.dart';
import 'title_match.dart';

const kHomeFeedTimeout = Duration(seconds: 15);
const _kFallbackSourceId = 'mangadex';

class HomeFeedResult {
  const HomeFeedResult({
    required this.items,
    this.failures = const {},
    this.usedFallback = false,
  });

  final List<ComicSummary> items;
  final Map<String, SourceError> failures;

  /// Bernilai `true` hanya saat semua sumber non-MangaDex gagal/kosong
  /// sehingga aggregator jatuh ke fallback darurat `mangadex`.
  final bool usedFallback;
}

/// Menggabungkan daftar dari beberapa sumber secara round-robin (interleave)
/// sambil melakukan deduplikasi berdasarkan judul yang dinormalisasi.
List<ComicSummary> interleaveAndDedup(
  List<List<ComicSummary>> lists, {
  int? limit,
}) {
  if (limit != null && limit <= 0) return const [];
  final maxLen = lists.fold<int>(0, (m, l) => l.length > m ? l.length : m);
  final seen = <String>{};
  final merged = <ComicSummary>[];

  for (var i = 0; i < maxLen; i++) {
    for (final list in lists) {
      if (i >= list.length) continue;
      final item = list[i];
      final normalized = normalizeTitle(item.title);
      final key = normalized.isNotEmpty
          ? normalized
          : '${item.sourceId}:${item.slug}';
      if (!seen.add(key)) continue;
      merged.add(item);
      if (limit != null && merged.length >= limit) {
        return List.unmodifiable(merged);
      }
    }
  }

  return List.unmodifiable(merged);
}

Future<({List<ComicSummary> items, Map<String, SourceError> failures})>
    _collectFrom(
  List<ComicSourceAdapter> sources,
  Future<List<ComicSummary>> Function(ComicSourceAdapter source) fetcher, {
  required Duration timeout,
  int? limit,
}) async {
  final tasks = sources.map((source) async {
    try {
      final items = await fetcher(source).timeout(timeout);
      return (id: source.id, items: items, error: null);
    } on TimeoutException {
      return (
        id: source.id,
        items: const <ComicSummary>[],
        error: const NetworkError('Sumber terlalu lama menjawab.'),
      );
    } on SourceError catch (e) {
      return (id: source.id, items: const <ComicSummary>[], error: e);
    } on Object {
      return (
        id: source.id,
        items: const <ComicSummary>[],
        error: const NetworkError(),
      );
    }
  }).toList(growable: false);

  final results = await Future.wait(tasks);
  final failures = <String, SourceError>{};
  final lists = <List<ComicSummary>>[];

  for (final r in results) {
    if (r.error != null) {
      failures[r.id] = r.error!;
    } else if (r.items.isNotEmpty) {
      lists.add(r.items);
    }
  }

  return (
    items: interleaveAndDedup(lists, limit: limit),
    failures: failures,
  );
}

Future<HomeFeedResult> _loadWithFallback(
  List<ComicSourceAdapter> activeSources,
  Future<List<ComicSummary>> Function(ComicSourceAdapter source) fetcher, {
  required Duration timeout,
  required int limit,
}) async {
  final primary =
      activeSources.where((s) => s.id != _kFallbackSourceId).toList();
  final fallback =
      activeSources.where((s) => s.id == _kFallbackSourceId).toList();

  final failures = <String, SourceError>{};

  if (primary.isNotEmpty) {
    final primaryRes = await _collectFrom(
      primary,
      fetcher,
      timeout: timeout,
      limit: limit,
    );
    failures.addAll(primaryRes.failures);
    if (primaryRes.items.isNotEmpty) {
      return HomeFeedResult(
        items: primaryRes.items,
        failures: Map.unmodifiable(failures),
        usedFallback: false,
      );
    }
  }

  if (fallback.isEmpty) {
    return HomeFeedResult(
      items: const [],
      failures: Map.unmodifiable(failures),
      usedFallback: false,
    );
  }

  final fallbackRes = await _collectFrom(
    fallback,
    fetcher,
    timeout: timeout,
    limit: limit,
  );
  failures.addAll(fallbackRes.failures);

  return HomeFeedResult(
    items: fallbackRes.items,
    failures: Map.unmodifiable(failures),
    usedFallback: true,
  );
}

/// Memuat daftar komik Spotlight Beranda dengan prioritas sumber non-MangaDex
/// dan fallback darurat ke `mangadex` bila semua sumber utama gagal/kosong.
Future<HomeFeedResult> loadHomeSpotlight(
  List<ComicSourceAdapter> activeSources, {
  int limit = 10,
  Duration timeout = kHomeFeedTimeout,
}) {
  return _loadWithFallback(
    activeSources,
    (source) => source.getSpotlightOrFallback(limit: limit),
    timeout: timeout,
    limit: limit,
  );
}

/// Memuat daftar komik Ranking Beranda per tab dengan prioritas sumber
/// non-MangaDex dan fallback darurat ke `mangadex` bila semua sumber utama gagal/kosong.
Future<HomeFeedResult> loadHomeRanking(
  List<ComicSourceAdapter> activeSources,
  RankingTab tab, {
  int page = 1,
  int limit = 15,
  Duration timeout = kHomeFeedTimeout,
}) {
  return _loadWithFallback(
    activeSources,
    (source) async => (await source.getRankingOrFallback(tab, page: page)).items,
    timeout: timeout,
    limit: limit,
  );
}

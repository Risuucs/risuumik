import 'dart:async';

import 'models.dart';
import 'source_adapter.dart';
import 'source_error.dart';
import 'title_match.dart';

const kSourceSearchTimeout = Duration(seconds: 15);

class ComicGroup {
  const ComicGroup({required this.title, required this.entries});

  final String title;
  final List<ComicSummary> entries;
}

class SearchResult {
  const SearchResult({required this.groups, required this.failures});

  final List<ComicGroup> groups;
  final Map<String, SourceError> failures;
}

class SourceManagerService {
  SourceManagerService(this._activeSources, {this._timeout = kSourceSearchTimeout});

  final List<ComicSourceAdapter> Function() _activeSources;
  final Duration _timeout;

  Future<SearchResult> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const SearchResult(groups: [], failures: {});
    }

    final sources = _activeSources();
    final failures = <String, SourceError>{};
    final collected = <ComicSummary>[];

    final tasks = sources.map((source) async {
      try {
        final result = await source.searchComics(trimmed).timeout(_timeout);
        return (id: source.id, items: result.items, error: null);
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
    }).toList();

    final results = await Future.wait(tasks);
    for (final r in results) {
      if (r.error != null) {
        failures[r.id] = r.error!;
      } else {
        collected.addAll(r.items);
      }
    }

    return SearchResult(
      groups: _groupByTitle(collected),
      failures: failures,
    );
  }

  Future<List<ComicSummary>> findAlternatives(
    String title, {
    required String excludeSourceId,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return const [];

    final sources =
        _activeSources().where((s) => s.id != excludeSourceId).toList();
    if (sources.isEmpty) return const [];

    final tasks = sources.map((source) async {
      try {
        final result = await source.searchComics(trimmed).timeout(_timeout);
        ComicSummary? best;
        var bestScore = 0.0;
        for (final item in result.items) {
          final score = titleSimilarity(trimmed, item.title);
          if (score >= kTitleMatchThreshold && score > bestScore) {
            best = item;
            bestScore = score;
          }
        }
        return best == null ? null : (item: best, score: bestScore);
      } on Object {
        return null;
      }
    }).toList();

    final found = (await Future.wait(tasks))
        .whereType<({ComicSummary item, double score})>()
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    return found.map((e) => e.item).toList();
  }

  List<ComicGroup> _groupByTitle(List<ComicSummary> items) {
    final groups = <({String title, List<ComicSummary> entries})>[];
    for (final item in items) {
      var placed = false;
      for (final group in groups) {
        if (titleSimilarity(group.title, item.title) >= kTitleMatchThreshold) {
          group.entries.add(item);
          placed = true;
          break;
        }
      }
      if (!placed) {
        groups.add((title: item.title, entries: [item]));
      }
    }
    return [
      for (final g in groups)
        ComicGroup(title: g.title, entries: List.unmodifiable(g.entries)),
    ];
  }
}

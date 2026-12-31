import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/adapters/mangadex_adapter.dart';
import '../../sources/home_feed.dart';
import '../../sources/models.dart';
import '../../sources/providers.dart';
import '../../sources/source_adapter.dart';
import '../../sources/source_error.dart';
import '../auth/providers.dart';
import '../chat/chat_message.dart';
import 'chapter_list.dart';
import 'comic_repository.dart';
import 'download_store.dart';
import 'downloads.dart';

typedef ComicRef = ({String sourceId, String slug});
typedef ComicData = ({
  ComicDetail detail,
  List<ComicChapter> chapters,
  ComicStats stats,
  String sourceName,
});
typedef HomeComics = ({
  List<ComicSummary> popular,
  List<ComicSummary> latest,
});

String comicPath(ComicSummary comic) =>
    '/komik/${comic.sourceId}/${Uri.encodeComponent(comic.slug)}';

final homeComicsProvider = FutureProvider<HomeComics>(
  (ref) async {
    final active = ref.watch(activeAdaptersProvider);
    final mangadex = active.whereType<MangaDexAdapter>().firstOrNull;
    if (mangadex == null) {
      return (popular: <ComicSummary>[], latest: <ComicSummary>[]);
    }
    final popular = await mangadex.getPopular();
    final latest = await mangadex.getLatestUpdates();
    return (popular: popular.items, latest: latest.items);
  },
  retry: (retryCount, error) => null,
);

final homeSpotlightProvider = FutureProvider<HomeFeedResult>(
  (ref) {
    final active = ref.watch(activeAdaptersProvider);
    return loadHomeSpotlight(active);
  },
  retry: (retryCount, error) => null,
);

final homeRankingProvider = FutureProvider.family<HomeFeedResult, RankingTab>(
  (ref, tab) {
    final active = ref.watch(activeAdaptersProvider);
    return loadHomeRanking(active, tab);
  },
  retry: (retryCount, error) => null,
);

/// Data dari unduhan saja, untuk saat sumber tidak bisa dihubungi.
ComicData? _offlineData(List<DownloadInfo> all, ComicRef comic) {
  final saved = all
      .where((d) => d.sourceId == comic.sourceId && d.comicSlug == comic.slug)
      .toList()
    ..sort((a, b) => (b.number ?? 0).compareTo(a.number ?? 0));
  if (saved.isEmpty) return null;
  return (
    detail: ComicDetail(
      sourceId: comic.sourceId,
      slug: comic.slug,
      title: saved.first.comicTitle,
      type: saved.first.type,
    ),
    chapters: [
      for (final d in saved)
        ComicChapter(
          slug: d.chapterSlug,
          title: d.chapterTitle,
          number: d.number,
        ),
    ],
    stats: const ComicStats(),
    sourceName: saved.first.sourceName,
  );
}

final comicProvider =
    FutureProvider.autoDispose.family<ComicData, ComicRef>(
  (ref, comic) async {
    final store = ref.watch(downloadStoreProvider);
    final adapter = ref
        .watch(allAdaptersProvider)
        .where((a) => a.id == comic.sourceId)
        .firstOrNull;
    if (adapter == null) {
      throw const ParseError('Sumber komik ini tidak tersedia.');
    }
    final ComicDetail detail;
    final List<ComicChapter> chapters;
    try {
      detail = await adapter.getComicDetail(comic.slug);
      chapters = uniqueChapters(await adapter.getChapters(comic.slug));
    } on SourceError {
      final offline = _offlineData(await store.list(), comic);
      if (offline == null) rethrow;
      return offline;
    }
    var stats = const ComicStats();
    if (adapter is MangaDexAdapter) {
      try {
        stats = await adapter.getStats(comic.slug);
      } on SourceError {
        // Statistik hanya pelengkap.
      }
    }
    return (
      detail: detail,
      chapters: chapters,
      stats: stats,
      sourceName: adapter.name,
    );
  },
  retry: (retryCount, error) => null,
);

/// Di-override di `main` dan di tes.
final comicRepositoryProvider = Provider<ComicRepository>(
    (ref) => throw UnimplementedError('comicRepositoryProvider'));

final favoriteProvider =
    FutureProvider.autoDispose.family<bool, ComicRef>((ref, comic) async {
  final userId = ref.watch(userIdProvider).value;
  if (userId == null) return false;
  return ref
      .watch(comicRepositoryProvider)
      .isFavorite(userId, comic.sourceId, comic.slug);
});

final favoritesProvider =
    FutureProvider.autoDispose<List<FavoriteComic>>(
  (ref) async {
    final userId = ref.watch(userIdProvider).value;
    if (userId == null) return const [];
    return ref.watch(comicRepositoryProvider).favorites(userId);
  },
  retry: (retryCount, error) => null,
);

/// Baris pertama tiap komik; [rows] sudah urut terbaru dulu.
List<HistoryEntry> latestPerComic(List<HistoryEntry> rows) {
  final seen = <String>{};
  return [
    for (final row in rows)
      if (seen.add(comicKey(row.sourceId, row.slug))) row,
  ];
}

final historyProvider = FutureProvider.autoDispose<List<HistoryEntry>>(
  (ref) async {
    final userId = ref.watch(userIdProvider).value;
    if (userId == null) return const [];
    final repository = ref.watch(comicRepositoryProvider);
    return latestPerComic(await repository.history(userId));
  },
  retry: (retryCount, error) => null,
);

final lastReadProvider =
    FutureProvider.autoDispose.family<LastRead?, ComicRef>((ref, comic) async {
  final userId = ref.watch(userIdProvider).value;
  if (userId == null) return null;
  return ref
      .watch(comicRepositoryProvider)
      .lastRead(userId, comic.sourceId, comic.slug);
});

typedef CommentsRef = ({String key, double? chapter});

final commentsProvider =
    FutureProvider.autoDispose.family<List<ChatMessage>, CommentsRef>(
  (ref, at) => ref
      .watch(comicRepositoryProvider)
      .comments(at.key, chapter: at.chapter),
);

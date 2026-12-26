import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/adapters/mangadex_adapter.dart';
import '../../sources/models.dart';
import '../../sources/providers.dart';
import '../../sources/source_error.dart';
import '../auth/providers.dart';
import '../chat/chat_message.dart';
import 'chapter_list.dart';
import 'comic_repository.dart';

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

final comicProvider =
    FutureProvider.autoDispose.family<ComicData, ComicRef>(
  (ref, comic) async {
    final adapter = ref
        .watch(allAdaptersProvider)
        .where((a) => a.id == comic.sourceId)
        .firstOrNull;
    if (adapter == null) {
      throw const ParseError('Sumber komik ini tidak tersedia.');
    }
    final detail = await adapter.getComicDetail(comic.slug);
    final chapters = uniqueChapters(await adapter.getChapters(comic.slug));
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

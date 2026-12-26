import 'package:supabase_flutter/supabase_flutter.dart';

import '../../sources/models.dart';
import '../chat/chat_message.dart';

typedef LastRead = ({String chapterSlug, double? chapterNumber});

typedef FavoriteComic = ({
  String sourceId,
  String slug,
  String title,
  Uri? cover,
  String category,
});

typedef HistoryEntry = ({
  String sourceId,
  String slug,
  String title,
  Uri? cover,
  String chapterSlug,
  String chapterTitle,
  int page,
  int totalPages,
});

String comicKey(String sourceId, String slug) => '$sourceId:$slug';

abstract class ComicRepository {
  /// 200 catatan baca terbaru, satu per chapter.
  Future<List<HistoryEntry>> history(String userId);
  /// Terbaru diubah dulu.
  Future<List<FavoriteComic>> favorites(String userId);

  /// [category]: `reading`, `completed`, atau `plan`.
  Future<void> setCategory(
    String userId,
    String sourceId,
    String slug,
    String category,
  );
  Future<bool> isFavorite(String userId, String sourceId, String slug);
  Future<void> setFavorite(
    String userId,
    ComicDetail comic, {
    required bool favorite,
  });
  Future<LastRead?> lastRead(String userId, String sourceId, String slug);

  Future<void> saveProgress(
    String userId,
    ComicDetail comic,
    ComicChapter chapter, {
    required int page,
    required int totalPages,
  });

  /// EXP dihitung server. True bila chapter ini memberi EXP baru.
  Future<bool> awardExp(String sourceId, String slug, String chapterSlug);

  /// Halaman terakhir yang disimpan untuk satu chapter, 0 bila belum ada.
  Future<int> lastPage(
    String userId,
    String sourceId,
    String slug,
    String chapterSlug,
  );

  /// Terbaru dulu. [chapter] null berarti komentar tingkat seri.
  Future<List<ChatMessage>> comments(String key, {double? chapter});
  Future<void> addComment(
    String userId,
    String key,
    String content, {
    double? chapter,
  });
  Future<void> deleteComment(String id);
}

class SupabaseComicRepository implements ComicRepository {
  SupabaseComicRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<HistoryEntry>> history(String userId) async {
    final rows = await _client
        .from('reading_history')
        .select('source_id, comic_slug, comic_title, cover_url, '
            'chapter_slug, chapter_title, last_page, total_pages')
        .eq('user_id', userId)
        .order('read_at', ascending: false)
        .limit(200);
    return [
      for (final row in rows)
        (
          sourceId: row['source_id'] as String,
          slug: row['comic_slug'] as String,
          title: row['comic_title'] as String,
          cover: Uri.tryParse(row['cover_url'] as String? ?? ''),
          chapterSlug: row['chapter_slug'] as String,
          chapterTitle: row['chapter_title'] as String? ?? 'Chapter',
          page: row['last_page'] as int,
          totalPages: row['total_pages'] as int,
        ),
    ];
  }

  @override
  Future<List<FavoriteComic>> favorites(String userId) async {
    final rows = await _client
        .from('user_favorites')
        .select('source_id, comic_slug, comic_title, cover_url, category')
        .eq('user_id', userId)
        .order('updated_at', ascending: false);
    return [
      for (final row in rows)
        (
          sourceId: row['source_id'] as String,
          slug: row['comic_slug'] as String,
          title: row['comic_title'] as String,
          cover: Uri.tryParse(row['cover_url'] as String? ?? ''),
          category: row['category'] as String,
        ),
    ];
  }

  @override
  Future<void> setCategory(
    String userId,
    String sourceId,
    String slug,
    String category,
  ) async {
    await _client
        .from('user_favorites')
        .update({'category': category})
        .eq('user_id', userId)
        .eq('source_id', sourceId)
        .eq('comic_slug', slug);
  }

  @override
  Future<bool> isFavorite(String userId, String sourceId, String slug) async {
    final row = await _client
        .from('user_favorites')
        .select('id')
        .eq('user_id', userId)
        .eq('source_id', sourceId)
        .eq('comic_slug', slug)
        .maybeSingle();
    return row != null;
  }

  @override
  Future<void> setFavorite(
    String userId,
    ComicDetail comic, {
    required bool favorite,
  }) async {
    final table = _client.from('user_favorites');
    if (favorite) {
      await table.upsert({
        'user_id': userId,
        'source_id': comic.sourceId,
        'comic_slug': comic.slug,
        'comic_title': comic.title,
        'cover_url': comic.cover?.toString(),
      }, onConflict: 'user_id,source_id,comic_slug');
    } else {
      await table
          .delete()
          .eq('user_id', userId)
          .eq('source_id', comic.sourceId)
          .eq('comic_slug', comic.slug);
    }
  }

  @override
  Future<LastRead?> lastRead(
    String userId,
    String sourceId,
    String slug,
  ) async {
    final row = await _client
        .from('reading_history')
        .select('chapter_slug, chapter_number')
        .eq('user_id', userId)
        .eq('source_id', sourceId)
        .eq('comic_slug', slug)
        .order('read_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    return (
      chapterSlug: row['chapter_slug'] as String,
      chapterNumber: (row['chapter_number'] as num?)?.toDouble(),
    );
  }

  @override
  Future<void> saveProgress(
    String userId,
    ComicDetail comic,
    ComicChapter chapter, {
    required int page,
    required int totalPages,
  }) async {
    await _client.from('reading_history').upsert({
      'user_id': userId,
      'source_id': comic.sourceId,
      'comic_slug': comic.slug,
      'comic_title': comic.title,
      'cover_url': comic.cover?.toString(),
      'chapter_slug': chapter.slug,
      'chapter_number': chapter.number,
      'chapter_title': chapter.title,
      'last_page': page,
      'total_pages': totalPages,
      'read_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,source_id,comic_slug,chapter_slug');
  }

  @override
  Future<bool> awardExp(
    String sourceId,
    String slug,
    String chapterSlug,
  ) async {
    final result = await _client.rpc<Map<String, dynamic>>(
      'award_chapter_exp',
      params: {
        'p_source_id': sourceId,
        'p_comic_slug': slug,
        'p_chapter_slug': chapterSlug,
      },
    );
    return result['awarded'] == true;
  }

  @override
  Future<int> lastPage(
    String userId,
    String sourceId,
    String slug,
    String chapterSlug,
  ) async {
    final row = await _client
        .from('reading_history')
        .select('last_page, total_pages')
        .eq('user_id', userId)
        .eq('source_id', sourceId)
        .eq('comic_slug', slug)
        .eq('chapter_slug', chapterSlug)
        .maybeSingle();
    if (row == null) return 0;
    final page = row['last_page'] as int;
    // Sudah tamat: mulai lagi dari awal.
    return page >= (row['total_pages'] as int) - 1 ? 0 : page;
  }

  @override
  Future<List<ChatMessage>> comments(String key, {double? chapter}) async {
    final query = _client
        .from('chapter_comments')
        .select('id, user_id, content, created_at, '
            'profiles(username, avatar_url)')
        .eq('comic_key', key);
    final filtered = chapter == null
        ? query.isFilter('chapter_number', null)
        : query.eq('chapter_number', chapter);
    final rows = await filtered
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(ChatMessage.fromMap).toList();
  }

  @override
  Future<void> addComment(
    String userId,
    String key,
    String content, {
    double? chapter,
  }) async {
    await _client.from('chapter_comments').insert({
      'user_id': userId,
      'comic_key': key,
      'chapter_number': chapter,
      'content': content,
    });
  }

  @override
  Future<void> deleteComment(String id) async {
    await _client.from('chapter_comments').delete().eq('id', id);
  }
}

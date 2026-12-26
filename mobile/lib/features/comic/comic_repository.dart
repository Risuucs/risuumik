import 'package:supabase_flutter/supabase_flutter.dart';

import '../../sources/models.dart';
import '../chat/chat_message.dart';

typedef LastRead = ({String chapterSlug, double? chapterNumber});

String comicKey(String sourceId, String slug) => '$sourceId:$slug';

abstract class ComicRepository {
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

  /// Komentar tingkat seri, terbaru dulu.
  Future<List<ChatMessage>> comments(String key);
  Future<void> addComment(String userId, String key, String content);
  Future<void> deleteComment(String id);
}

class SupabaseComicRepository implements ComicRepository {
  SupabaseComicRepository(this._client);

  final SupabaseClient _client;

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
  Future<List<ChatMessage>> comments(String key) async {
    final rows = await _client
        .from('chapter_comments')
        .select('id, user_id, content, created_at, '
            'profiles(username, avatar_url)')
        .eq('comic_key', key)
        .isFilter('chapter_number', null)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(ChatMessage.fromMap).toList();
  }

  @override
  Future<void> addComment(String userId, String key, String content) async {
    await _client.from('chapter_comments').insert({
      'user_id': userId,
      'comic_key': key,
      'content': content,
    });
  }

  @override
  Future<void> deleteComment(String id) async {
    await _client.from('chapter_comments').delete().eq('id', id);
  }
}

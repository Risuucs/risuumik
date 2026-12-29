import 'package:supabase_flutter/supabase_flutter.dart';

const kReviewMaxLength = 300;
const kReviewListLimit = 500;

typedef ReviewSummary = ({double? average, int count, int totalDownloads});
typedef MyReview = ({int rating, String comment});

class PublicReview {
  const PublicReview({
    required this.id,
    required this.name,
    required this.username,
    required this.handle,
    required this.tagCode,
    required this.avatarUrl,
    required this.rating,
    required this.comment,
    required this.verified,
    required this.createdAt,
    required this.level,
    required this.isDeveloper,
  });

  factory PublicReview.fromMap(Map<String, dynamic> map) => PublicReview(
        id: map['id'] as String,
        name: map['name'] as String? ?? 'Anonim',
        username: map['username'] as String?,
        handle: map['handle'] as String? ?? '',
        tagCode: map['tag_code'] as String? ?? '',
        avatarUrl: map['avatar_url'] as String?,
        rating: (map['rating'] as num).toInt(),
        comment: map['comment'] as String?,
        verified: map['verified'] as bool? ?? false,
        createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
        level: (map['level'] as num?)?.toInt(),
        isDeveloper: map['is_developer'] as bool? ?? false,
      );

  final String id;
  final String name;
  final String? username;
  final String handle;
  final String tagCode;
  final String? avatarUrl;
  final int rating;
  final String? comment;
  final bool verified;
  final DateTime createdAt;
  final int? level;
  final bool isDeveloper;

  String get handleTag => handle.isEmpty ? tagCode : '@$handle $tagCode';
}

abstract class ReviewRepository {
  /// Gabungan ulasan aplikasi dan web beserta total unduhan.
  Future<ReviewSummary> summary();

  /// Daftar ulasan publik terbaru dulu.
  Future<List<PublicReview>> listReviews({int limit = kReviewListLimit});

  /// Ulasan akun yang sedang login, null bila belum ada.
  Future<MyReview?> mine();

  /// Membuat atau memperbarui ulasan satu pintu lewat `submit_web_review`.
  /// Mengembalikan `true` bila akun mendapat bonus `+1.000 EXP`.
  Future<bool> submit(int rating, String comment);

  /// Menghapus ulasan milik akun sendiri (`delete_app_review`).
  Future<void> deleteMine();
}

class SupabaseReviewRepository implements ReviewRepository {
  SupabaseReviewRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ReviewSummary> summary() async {
    final row = await _client
        .from('public_app_stats')
        .select('average_rating, review_count, total_downloads')
        .single();
    return (
      average: (row['average_rating'] as num?)?.toDouble(),
      count: (row['review_count'] as num).toInt(),
      totalDownloads: (row['total_downloads'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<List<PublicReview>> listReviews({int limit = kReviewListLimit}) async {
    final rows = await _client.rpc<List<dynamic>>(
      'list_reviews',
      params: {'p_limit': limit},
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map(PublicReview.fromMap)
        .toList();
  }

  @override
  Future<MyReview?> mine() async {
    final rows = await _client.rpc<List<dynamic>>('my_app_review');
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    return (
      rating: (row['rating'] as num).toInt(),
      comment: row['comment'] as String? ?? '',
    );
  }

  @override
  Future<bool> submit(int rating, String comment) async {
    final res = await _client.rpc<dynamic>(
      'submit_web_review',
      params: {'p_rating': rating, 'p_comment': comment},
    );
    if (res is Map<String, dynamic>) {
      return res['awarded'] == true;
    }
    return false;
  }

  @override
  Future<void> deleteMine() async {
    await _client.rpc<void>('delete_app_review');
  }
}

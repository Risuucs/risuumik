import 'package:supabase_flutter/supabase_flutter.dart';

const kReviewMaxLength = 300;

typedef ReviewSummary = ({double? average, int count});
typedef MyReview = ({int rating, String comment});

abstract class ReviewRepository {
  /// Gabungan ulasan aplikasi dan web.
  Future<ReviewSummary> summary();

  /// Ulasan akun yang sedang login, null bila belum ada.
  Future<MyReview?> mine();

  /// Membuat atau memperbarui ulasan sendiri.
  Future<void> submit(int rating, String comment);
}

class SupabaseReviewRepository implements ReviewRepository {
  SupabaseReviewRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ReviewSummary> summary() async {
    final row = await _client
        .from('public_app_stats')
        .select('average_rating, review_count')
        .single();
    return (
      average: (row['average_rating'] as num?)?.toDouble(),
      count: (row['review_count'] as num).toInt(),
    );
  }

  @override
  Future<MyReview?> mine() async {
    final rows = await _client.rpc<List<dynamic>>('my_app_review');
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    return (
      rating: row['rating'] as int,
      comment: row['comment'] as String? ?? '',
    );
  }

  @override
  Future<void> submit(int rating, String comment) async {
    await _client.rpc<void>(
      'submit_app_review',
      params: {'p_rating': rating, 'p_comment': comment},
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/providers.dart';
import 'review_repository.dart';

/// Di-override di `main` dan di tes.
final reviewRepositoryProvider = Provider<ReviewRepository>(
    (ref) => throw UnimplementedError('reviewRepositoryProvider'));

final reviewSummaryProvider = FutureProvider.autoDispose<ReviewSummary>(
  (ref) => ref.watch(reviewRepositoryProvider).summary(),
  retry: (retryCount, error) => null,
);

final reviewListProvider = FutureProvider.autoDispose<List<PublicReview>>(
  (ref) => ref.watch(reviewRepositoryProvider).listReviews(),
  retry: (retryCount, error) => null,
);

final myReviewProvider = FutureProvider.autoDispose<MyReview?>(
  (ref) async {
    final userId = ref.watch(userIdProvider).value;
    if (userId == null) return null;
    return ref.watch(reviewRepositoryProvider).mine();
  },
  retry: (retryCount, error) => null,
);

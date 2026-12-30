/// Aturan murni tab Ulasan dan Statistik Komunitas.
library;

import 'review_repository.dart';

const kReviewsPageSize = 6;
const kReviewBonusExp = 1000;
const kReviewFilterChips = [0, 5, 4, 3, 2, 1];

/// Urutan tab di `/komunitas`:
/// Leaderboard (0), Info (1), Obrolan (2), Ulasan (3), Cari Member (4).
int communityTabIndex(String? tab) => switch (tab) {
      'leaderboard' => 0,
      'info' => 1,
      'obrolan' => 2,
      'ulasan' => 3,
      'member' => 4,
      _ => 0,
    };

List<PublicReview> filterReviews(List<PublicReview> reviews, int starFilter) {
  if (starFilter == 0) return reviews;
  return reviews.where((r) => r.rating == starFilter).toList();
}

int countReviewsForStar(List<PublicReview> reviews, int star) {
  if (star == 0) return reviews.length;
  return reviews.where((r) => r.rating == star).length;
}

double ratingBarRatio(int count, int total) {
  if (total <= 0) return 0;
  return (count / total).clamp(0.0, 1.0).toDouble();
}

List<PublicReview> visibleReviews(
  List<PublicReview> matched, {
  required bool showAll,
}) {
  if (showAll || matched.length <= kReviewsPageSize) return matched;
  return matched.sublist(0, kReviewsPageSize);
}

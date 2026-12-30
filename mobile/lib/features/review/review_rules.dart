/// Aturan murni tab Ulasan dan Statistik Komunitas.
library;

import 'review_repository.dart';

const kReviewsPageSize = 6;
const kReviewBonusExp = 1000;
const kReviewFilterChips = [0, 5, 4, 3, 2, 1];

/// Urutan tab di `/komunitas`: Ulasan (0), Obrolan (1), Cari Member (2).
int communityTabIndex(String? tab) => switch (tab) {
      'obrolan' => 1,
      'member' => 2,
      'ulasan' => 0,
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

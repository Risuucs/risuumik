import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/announcement/announcement_rules.dart';
import 'package:risuumik/features/review/review_repository.dart';
import 'package:risuumik/features/review/review_rules.dart';

PublicReview _rev(String id, int rating) => PublicReview(
      id: id,
      name: 'User $id',
      username: 'user$id',
      handle: 'user$id',
      tagCode: '#$id',
      avatarUrl: null,
      rating: rating,
      comment: 'komentar $id',
      verified: true,
      createdAt: DateTime.utc(2026, 12, 29),
      level: 5,
      isDeveloper: false,
    );

void main() {
  test('communityTabIndex memetakan query tab', () {
    expect(communityTabIndex(null), 0);
    expect(communityTabIndex('leaderboard'), 0);
    expect(communityTabIndex('info'), 1);
    expect(communityTabIndex('obrolan'), 2);
    expect(communityTabIndex('ulasan'), 3);
    expect(communityTabIndex('member'), 4);
  });

  test('filterReviews, countReviewsForStar, ratingBarRatio, visibleReviews', () {
    final list = [
      _rev('1', 5),
      _rev('2', 5),
      _rev('3', 4),
      _rev('4', 3),
      _rev('5', 2),
      _rev('6', 1),
      _rev('7', 5),
    ];

    expect(filterReviews(list, 0).length, 7);
    expect(filterReviews(list, 5).length, 3);
    expect(filterReviews(list, 4).length, 1);

    expect(countReviewsForStar(list, 0), 7);
    expect(countReviewsForStar(list, 5), 3);
    expect(countReviewsForStar(list, 1), 1);

    expect(ratingBarRatio(0, 0), 0);
    expect(ratingBarRatio(3, 6), 0.5);
    expect(ratingBarRatio(10, 5), 1.0);

    expect(visibleReviews(list, showAll: false).length, kReviewsPageSize);
    expect(visibleReviews(list, showAll: true).length, 7);
  });

  test('announcement_rules mengecualikan reader, admin, dan auth', () {
    expect(isAnnouncementExcluded('/'), isFalse);
    expect(isAnnouncementExcluded('/komunitas'), isFalse);
    expect(isAnnouncementExcluded('/baca/src/slug/ch1'), isTrue);
    expect(isAnnouncementExcluded('/admin'), isTrue);
    expect(isAnnouncementExcluded('/auth/callback'), isTrue);

    expect(isReviewTabPath('/komunitas', 'ulasan'), isTrue);
    expect(isReviewTabPath('/komunitas', 'obrolan'), isFalse);
    expect(isReviewTabPath('/profil', 'ulasan'), isFalse);
  });
}

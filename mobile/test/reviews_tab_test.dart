import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:risuumik/core/shell.dart';
import 'package:risuumik/features/profile/profile.dart';
import 'package:risuumik/features/review/review_repository.dart';
import 'package:risuumik/features/review/widgets/reviews_tab.dart';

import 'fakes.dart';

final _devProfile = Profile(
  username: 'admin',
  handle: 'admin',
  tagCode: '#1',
  avatarUrl: null,
  exp: 5000,
  level: 51,
  streakDays: 10,
  petName: 'Byte',
  petLevel: 2,
  petExp: 500,
  createdAt: DateTime.utc(2026, 1, 1),
  isDeveloper: true,
);

List<PublicReview> _sampleReviews(int count) => List.generate(
      count,
      (i) => PublicReview(
        id: 'r${i + 1}',
        name: 'Pembaca ${i + 1}',
        username: 'pembaca${i + 1}',
        handle: 'pembaca${i + 1}',
        tagCode: '#${i + 10}',
        avatarUrl: null,
        rating: i == 0 ? 4 : 5,
        comment: 'Ulasan ke-${i + 1}',
        verified: true,
        createdAt: DateTime.utc(2026, 12, 29),
        level: 10,
        isDeveloper: false,
      ),
    );

void main() {
  testWidgets(
      'tab Ulasan: statistik, filter bintang, lihat semua, dan badge terverifikasi',
      (tester) async {
    final reviewRepo = FakeReviewRepository()
      ..totalDownloads = 1500
      ..reviews = _sampleReviews(8);

    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository(),
        review: reviewRepo,
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(BottomBar)))
        .push('/komunitas?tab=ulasan');
    await tester.pumpAndSettle();

    expect(find.text('1.500'), findsOneWidget);
    expect(find.text('Total Unduhan'), findsOneWidget);
    expect(find.text('Akun RisuuMik'), findsWidgets);
    expect(find.text('Terverifikasi'), findsWidgets);

    expect(find.byKey(const Key('ulasan-r1')), findsOneWidget);
    expect(find.byKey(const Key('ulasan-r7')), findsNothing);

    final toggle = find.byKey(const Key('toggle-semua-ulasan'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ulasan-r7')), findsOneWidget);

    final starBar4 = find.byKey(const Key('bar-bintang-4'));
    await tester.scrollUntilVisible(
      starBar4,
      -300,
      scrollable: find
          .descendant(
            of: find.byType(ReviewsTab),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(starBar4);
    await tester.pumpAndSettle();
    await tester.tap(starBar4);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ulasan-r1')), findsOneWidget);
    expect(find.byKey(const Key('ulasan-r2')), findsNothing);
  });

  testWidgets('developer dapat menghapus ulasan orang lain dengan konfirmasi',
      (tester) async {
    final reviewRepo = FakeReviewRepository()..reviews = _sampleReviews(1);
    final mod = FakeModerationRepository();

    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository({'u1': _devProfile}),
        review: reviewRepo,
        moderation: mod,
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(BottomBar)))
        .push('/komunitas?tab=ulasan');
    await tester.pumpAndSettle();

    final deleteBtn = find.byKey(const Key('admin-hapus-ulasan-r1'));
    await tester.ensureVisible(deleteBtn);
    await tester.pumpAndSettle();
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();
    expect(find.text('Hapus ulasan pengguna lain?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-hapus-ulasan-ok')));
    await tester.pumpAndSettle();

    expect(mod.deletedReviews, ['r1']);
    expect(find.byKey(const Key('ulasan-r1')), findsNothing);
  });
}

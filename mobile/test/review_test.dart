import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:risuumik/features/auth/providers.dart';
import 'package:risuumik/features/moderation/moderation_providers.dart';
import 'package:risuumik/features/review/review_providers.dart';
import 'package:risuumik/features/review/widgets/rating_card.dart';

import 'fakes.dart';

Future<void> _buka(
  WidgetTester tester,
  FakeReviewRepository repository, {
  String? userId = 'u1',
}) async {
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (context, state) =>
          const Scaffold(body: SingleChildScrollView(child: RatingCard())),
    ),
    GoRoute(
      path: '/masuk',
      builder: (context, state) => const Scaffold(body: Text('layar masuk')),
    ),
    GoRoute(
      path: '/daftar',
      builder: (context, state) => const Scaffold(body: Text('layar daftar')),
    ),
  ]);
  await tester.pumpWidget(ProviderScope(
    retry: (retryCount, error) => null,
    overrides: [
      authRepositoryProvider
          .overrideWithValue(FakeAuthRepository(userId: userId)),
      profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      moderationRepositoryProvider
          .overrideWithValue(FakeModerationRepository()),
      reviewRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ringkasan rating dan kirim ulasan pertama', (tester) async {
    final repository = FakeReviewRepository();
    await _buka(tester, repository);
    expect(find.text('5.0 / 5.0'), findsOneWidget);
    expect(find.text('2 Ulasan'), findsOneWidget);
    expect(find.text('Ketuk bintang di atas untuk memberi penilaian!'),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('bintang-kartu-4')));
    await tester.pumpAndSettle();
    expect(find.text('4/5'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('komentar-ulasan')), ' mantap ');
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pumpAndSettle();

    expect(repository.submitted, [(rating: 4, comment: 'mantap')]);
    expect(find.text('Ulasan tersimpan. Terima kasih!'), findsOneWidget);
    expect(find.text('Kamu sudah memberi 4/5 — ketuk untuk edit'),
        findsOneWidget);
  });

  testWidgets('edit: form terisi ulasan lama', (tester) async {
    final repository = FakeReviewRepository()
      ..own = (rating: 3, comment: 'lumayan');
    await _buka(tester, repository);
    await tester.tap(find.text('Edit Ulasan'));
    await tester.pumpAndSettle();
    expect(find.text('3/5'), findsOneWidget);
    expect(find.text('lumayan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bintang-5')));
    await tester.tap(find.text('Perbarui Ulasan'));
    await tester.pumpAndSettle();
    expect(repository.submitted, [(rating: 5, comment: 'lumayan')]);
  });

  testWidgets('gagal kirim: form tetap terbuka', (tester) async {
    final repository = FakeReviewRepository()..submitError = StateError('x');
    await _buka(tester, repository);
    await tester.tap(find.byKey(const Key('bintang-kartu-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Ulasan gagal dikirim. Periksa koneksi lalu coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Kirim Ulasan'), findsOneWidget);
  });

  testWidgets('tamu diajak masuk', (tester) async {
    final repository = FakeReviewRepository();
    await _buka(tester, repository, userId: null);
    expect(find.text('2 Ulasan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bintang-kartu-5')));
    await tester.pumpAndSettle();
    expect(find.text('Butuh akun'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('layar masuk'), findsOneWidget);
    expect(repository.submitted, isEmpty);
  });

  testWidgets('gagal memuat rating lalu coba lagi', (tester) async {
    final repository = FakeReviewRepository()..summaryError = StateError('x');
    await _buka(tester, repository);
    expect(find.text('Gagal memuat rating.'), findsOneWidget);
    repository.summaryError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('5.0 / 5.0'), findsOneWidget);
  });

  testWidgets('submit ulasan dengan bonus EXP menampilkan +1.000 EXP',
      (tester) async {
    final repository = FakeReviewRepository()..awardOnSubmit = true;
    await _buka(tester, repository);
    await tester.tap(find.byKey(const Key('bintang-kartu-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Ulasan tersimpan! Kamu mendapat +1.000 EXP.'),
      findsOneWidget,
    );
  });

  testWidgets('hapus ulasan sendiri lewat konfirmasi', (tester) async {
    final repository = FakeReviewRepository()
      ..own = (rating: 4, comment: 'bagus');
    await _buka(tester, repository);
    await tester.tap(find.text('Edit Ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hapus-ulasan-saya')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('konfirmasi-hapus-ulasan')));
    await tester.pumpAndSettle();
    expect(repository.deleteMineCalls, 1);
    expect(find.text('Ulasan dihapus.'), findsOneWidget);
  });
}

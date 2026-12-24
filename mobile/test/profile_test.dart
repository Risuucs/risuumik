import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('tamu: penjelasan, tombol Masuk dan Daftar', (tester) async {
    await tester.pumpWidget(
        buildTestApp(FakeAuthRepository(), FakeProfileRepository()));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    expect(find.textContaining('tamu'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });

  testWidgets('login: avatar, username, tag, level, Keluar', (tester) async {
    await tester.pumpWidget(buildTestApp(
        FakeAuthRepository(userId: 'u1'), FakeProfileRepository()));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    expect(find.text('R'), findsOneWidget);
    expect(find.text('risuu'), findsOneWidget);
    expect(find.text('#4177353'), findsOneWidget);
    expect(find.text('##4177353'), findsNothing);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.textContaining('Teman'), findsNothing);
    expect(find.textContaining('Suka'), findsNothing);
  });

  testWidgets('fetch gagal: Coba lagi lalu berhasil', (tester) async {
    final profil = FakeProfileRepository()..error = Exception('x');
    await tester.pumpWidget(
        buildTestApp(FakeAuthRepository(userId: 'u1'), profil));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    expect(find.text('Gagal memuat profil.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);

    profil.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('risuu'), findsOneWidget);
  });

  testWidgets('ganti akun: profil lama tidak terlihat', (tester) async {
    final auth = FakeAuthRepository(userId: 'u1');
    await tester.pumpWidget(buildTestApp(auth, FakeProfileRepository()));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    expect(find.text('risuu'), findsOneWidget);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('risuu'), findsNothing);

    auth.userIdOnAuth = 'u2';
    await auth.signIn(email: 'b@b.co', password: 'abcdef');
    await tester.pumpAndSettle();
    expect(find.text('risuu'), findsNothing);
    expect(find.text('budi'), findsOneWidget);
  });

  testWidgets('keluar tanpa internet: kembali ke tamu tanpa crash',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'u1')..error = Exception('offline');
    await tester.pumpWidget(buildTestApp(auth, FakeProfileRepository()));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

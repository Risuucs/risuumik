import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/profile/profile.dart';
import 'package:risuumik/features/profile/reading_stats.dart';
import 'package:risuumik/features/profile/widgets/profile_header.dart';

import 'fakes.dart';

final _now = DateTime.utc(2026, 12, 25, 3);

Future<void> _bukaProfil(WidgetTester tester, FakeAuthRepository auth,
    FakeProfileRepository profil) async {
  await tester.pumpWidget(buildTestApp(auth, profil, now: _now));
  await tester.pumpAndSettle();
  await bukaTab(tester, 'Profil');
}

Finder _di(String key, String teks) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(teks));

class _StatsGagal implements ReadingStatsRepository {
  @override
  Future<ReadingStats> fetch(String userId) async => throw Exception('x');
}

void main() {
  testWidgets('tamu: penjelasan, tombol Masuk dan Daftar, pengaturan tampil',
      (tester) async {
    await _bukaProfil(tester, FakeAuthRepository(), FakeProfileRepository());
    expect(find.textContaining('tamu'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.byKey(const Key('pengaturan')), findsOneWidget);
  });

  testWidgets('login: header, waktu akun, statistik, kartu Pet',
      (tester) async {
    await _bukaProfil(
        tester, FakeAuthRepository(userId: 'u1'), FakeProfileRepository());
    expect(find.text('R'), findsOneWidget);
    expect(find.text('risuu'), findsOneWidget);
    expect(find.text('@risuu #4177353'), findsOneWidget);
    expect(find.text('##4177353'), findsNothing);
    expect(
        find.descendant(
            of: find.byType(ProfileHeader), matching: find.text('Lvl. 1')),
        findsOneWidget);
    expect(find.text('1 hari'), findsOneWidget);
    expect(find.text('EXP 0 / 100'), findsOneWidget);
    expect(find.text('Kelola Profil'), findsOneWidget);

    expect(find.text('Bergabung'), findsOneWidget);
    expect(find.text('25 Des 2026'), findsOneWidget);
    expect(find.text('Umur Akun'), findsOneWidget);
    expect(find.text('0 hr'), findsOneWidget);

    expect(find.text('STATISTIK'), findsOneWidget);
    expect(_di('stat-bab', 'Chapter dibaca'), findsOneWidget);
    expect(_di('stat-bab', '0'), findsOneWidget);
    expect(_di('stat-komik', 'Komik dibaca'), findsOneWidget);
    expect(_di('stat-komik', '0'), findsOneWidget);
    expect(_di('stat-menit', 'Menit membaca'), findsOneWidget);
    expect(_di('stat-menit', '0'), findsOneWidget);

    expect(_di('kartu-pet', 'Risuu'), findsOneWidget);
    expect(_di('kartu-pet', 'Lvl. 1'), findsOneWidget);

    expect(find.text('Keluar'), findsNothing);
    expect(find.textContaining('Teman'), findsNothing);
    expect(find.textContaining('Suka'), findsNothing);
  });

  testWidgets('EXP di dalam level: 1463 tampil 63 / 100', (tester) async {
    final p = Profile.fromMap({
      'username': 'risuu',
      'tag_code': '#4177353',
      'avatar_url': null,
      'exp': 1463,
      'level': 3,
      'streak_days': 1,
      'pet_name': 'Risuu',
      'pet_level': 1,
      'pet_exp': 0,
      'created_at': '2026-12-24T17:30:00+00:00',
    });
    await _bukaProfil(tester, FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository({'u1': p}));
    expect(find.text('EXP 63 / 100'), findsOneWidget);
  });

  testWidgets('badge gelar membuka dan menutup daftar gelar', (tester) async {
    await _bukaProfil(
        tester, FakeAuthRepository(userId: 'u1'), FakeProfileRepository());
    const panel = Key('daftar-gelar');
    expect(find.byKey(panel), findsNothing);

    await tester.tap(find.byKey(const Key('buka-gelar')));
    await tester.pumpAndSettle();
    expect(find.byKey(panel), findsOneWidget);
    expect(_di('daftar-gelar', '9 level lagi (900 EXP) ke Knight'),
        findsOneWidget);
    expect(_di('daftar-gelar', 'Saat ini'), findsOneWidget);
    expect(_di('daftar-gelar', 'Lv 10–49'), findsOneWidget);
    expect(_di('daftar-gelar', 'mulai 99.900 EXP'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('buka-gelar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('buka-gelar')));
    await tester.pumpAndSettle();
    expect(find.byKey(panel), findsNothing);
  });

  testWidgets('Developer: badge override di header', (tester) async {
    final p = Profile.fromMap({
      'username': 'dev',
      'tag_code': '#1',
      'avatar_url': null,
      'exp': 0,
      'level': 1,
      'streak_days': 0,
      'pet_name': 'Risuu',
      'pet_level': 1,
      'pet_exp': 0,
      'created_at': '2026-12-24T17:30:00+00:00',
      'handle': 'dev',
      'is_developer': true,
    });
    await _bukaProfil(tester, FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository({'u1': p}));
    expect(
        find.descendant(
            of: find.byType(ProfileHeader), matching: find.text('Developer')),
        findsOneWidget);
  });

  testWidgets('statistik gagal dimuat tampil —, bukan 0', (tester) async {
    await tester.pumpWidget(buildTestApp(
        FakeAuthRepository(userId: 'u1'), FakeProfileRepository(),
        now: _now, stats: _StatsGagal()));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    for (final key in ['stat-bab', 'stat-komik', 'stat-menit']) {
      expect(_di(key, '—'), findsOneWidget);
      expect(_di(key, '0'), findsNothing);
    }
  });

  testWidgets('foto gagal dimuat jatuh ke huruf awal tanpa exception',
      (tester) async {
    final profil = FakeProfileRepository({
      'u1': profilA.copyWith(avatarUrl: 'https://example.invalid/a.jpg'),
    });
    await _bukaProfil(tester, FakeAuthRepository(userId: 'u1'), profil);
    await tester.pumpAndSettle();
    expect(find.text('R'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fetch gagal: Coba lagi lalu berhasil', (tester) async {
    final profil = FakeProfileRepository()..error = Exception('x');
    await _bukaProfil(tester, FakeAuthRepository(userId: 'u1'), profil);
    expect(find.text('Gagal memuat profil.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);

    profil.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('risuu'), findsOneWidget);
  });

  testWidgets('Pengaturan: Keluar kembali ke Profil tamu', (tester) async {
    final auth = FakeAuthRepository(userId: 'u1');
    await _bukaProfil(tester, auth, FakeProfileRepository());
    await tester.tap(find.byKey(const Key('pengaturan')));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('risuu'), findsNothing);
  });

  testWidgets('ganti akun: profil lama tidak terlihat', (tester) async {
    final auth = FakeAuthRepository(userId: 'u1');
    await _bukaProfil(tester, auth, FakeProfileRepository());
    expect(find.text('risuu'), findsOneWidget);

    await keluarLewatPengaturan(tester);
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
    await _bukaProfil(tester, auth, FakeProfileRepository());
    await keluarLewatPengaturan(tester);
    expect(find.text('Masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

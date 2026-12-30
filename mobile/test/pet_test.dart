import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:risuumik/core/shell.dart';
import 'package:risuumik/features/profile/profile.dart';

import 'fakes.dart';

const _simpan = Key('simpan-nama-pet');

Future<void> _bukaPet(WidgetTester tester, FakeAuthRepository auth,
    FakeProfileRepository profil) async {
  await tester.pumpWidget(buildTestApp(auth, profil));
  await tester.pumpAndSettle();
  await bukaTab(tester, 'Profil');
  GoRouter.of(tester.element(find.byType(BottomBar))).push('/profil/pet');
  await tester.pumpAndSettle();
}

Future<void> _isiNama(WidgetTester tester, String nama) async {
  await tester.tap(find.byKey(const Key('ubah-nama-pet')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('pet-name')), nama);
}

Future<void> _ketukSimpan(WidgetTester tester) async {
  await tester.tap(find.byKey(_simpan));
  await tester.pumpAndSettle();
}

String? _namaDiLayar(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('nama-pet'))).data;

void main() {
  testWidgets('menampilkan nama, level, EXP, suasana, dan penjelasan',
      (tester) async {
    await _bukaPet(
        tester, FakeAuthRepository(userId: 'u1'), FakeProfileRepository());
    expect(find.text('Kelola Pet'), findsOneWidget);
    expect(_namaDiLayar(tester), 'Risuu');
    expect(find.text('Lvl. 1'), findsOneWidget);
    expect(find.text('EXP 0 / 500'), findsOneWidget);
    expect(find.text('Suasana: senang'), findsOneWidget);
    expect(
        find.text('Risuu tumbuh saat kamu selesai membaca chapter. '
            'Mulai baca untuk menambah EXP-nya.'),
        findsOneWidget);
  });

  testWidgets('EXP pet di dalam level: 520 tampil 20 / 500', (tester) async {
    final p = Profile.fromMap({
      'username': 'risuu',
      'tag_code': '#4177353',
      'avatar_url': null,
      'exp': 0,
      'level': 1,
      'streak_days': 1,
      'pet_name': 'Risuu',
      'pet_level': 2,
      'pet_exp': 520,
      'created_at': '2026-12-24T17:30:00+00:00',
    });
    await _bukaPet(tester, FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository({'u1': p}));
    expect(find.text('Lvl. 2'), findsOneWidget);
    expect(find.text('EXP 20 / 500'), findsOneWidget);
  });

  testWidgets('nama kosong, spasi, 21 karakter, dan 21 emoji ditolak',
      (tester) async {
    final profil = FakeProfileRepository();
    await _bukaPet(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _isiNama(tester, '');
    for (final nama in ['', '   ', 'a' * 21, '🐱' * 21]) {
      await tester.enterText(find.byKey(const Key('pet-name')), nama);
      await _ketukSimpan(tester);
      expect(find.text('Nama pet wajib 1-20 karakter.'), findsOneWidget);
    }
    expect(profil.updateCalls, isEmpty);
  });

  testWidgets('20 emoji diterima', (tester) async {
    final profil = FakeProfileRepository();
    await _bukaPet(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _isiNama(tester, '🐱' * 20);
    await _ketukSimpan(tester);
    expect(profil.updateCalls.single.value, '🐱' * 20);
  });

  testWidgets('nama di-trim, disimpan, dan tampil', (tester) async {
    final profil = FakeProfileRepository();
    await _bukaPet(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _isiNama(tester, '  Mochi  ');
    await _ketukSimpan(tester);
    expect(profil.updateCalls,
        [(column: 'pet_name', userId: 'u1', value: 'Mochi')]);
    expect(find.byKey(_simpan), findsNothing);
    expect(_namaDiLayar(tester), 'Mochi');
  });

  testWidgets('tombol simpan nonaktif selama menyimpan', (tester) async {
    final profil = FakeProfileRepository()..updateGate = Completer<void>();
    await _bukaPet(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _isiNama(tester, 'Mochi');
    await tester.tap(find.byKey(_simpan));
    await tester.pump();
    expect(
        tester.widget<FilledButton>(find.byKey(_simpan)).onPressed, isNull);
    profil.updateGate!.complete();
    await tester.pumpAndSettle();
    expect(_namaDiLayar(tester), 'Mochi');
  });

  for (final (error, pesan) in [
    (Exception('x'), 'Terjadi kesalahan. Coba lagi.'),
    (
      const SocketException('offline'),
      'Tidak ada koneksi internet. Coba lagi.'
    ),
  ]) {
    testWidgets('simpan gagal: $pesan', (tester) async {
      final profil = FakeProfileRepository()..updateError = error;
      await _bukaPet(tester, FakeAuthRepository(userId: 'u1'), profil);
      await _isiNama(tester, 'Mochi');
      await _ketukSimpan(tester);
      expect(find.text(pesan), findsOneWidget);
      expect(_namaDiLayar(tester), 'Risuu');
      expect(tester.widget<FilledButton>(find.byKey(_simpan)).onPressed,
          isNotNull);
    });
  }

  testWidgets('simpan macet: pesan jaringan setelah 30 detik', (tester) async {
    final profil = FakeProfileRepository()..updateGate = Completer<void>();
    await _bukaPet(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _isiNama(tester, 'Mochi');
    await tester.tap(find.byKey(_simpan));
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada koneksi internet. Coba lagi.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(_simpan)).onPressed,
        isNotNull);
  });

  testWidgets('tersimpan tetapi muat ulang gagal: layar tetap tampil',
      (tester) async {
    final profil = FakeProfileRepository();
    await _bukaPet(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _isiNama(tester, 'Mochi');
    profil.error = Exception('offline');
    await _ketukSimpan(tester);
    expect(find.text('Gagal memuat profil.'), findsNothing);
    expect(find.byKey(const Key('nama-pet')), findsOneWidget);
  });

  testWidgets('keluar saat dialog terbuka: kembali ke Profil tamu',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'u1');
    await _bukaPet(tester, auth, FakeProfileRepository());
    await _isiNama(tester, 'Mochi');
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byKey(_simpan), findsNothing);
    expect(find.text('Kelola Pet'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

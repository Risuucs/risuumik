import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/app_version.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'fakes.dart';

const _deskripsi = Key('lapor-deskripsi');
const _kirim = Key('lapor-kirim');
const _isi = 'Aplikasi tertutup sendiri saat dibuka';

Future<void> _buka(WidgetTester tester, FakeAuthRepository auth,
    FakeBugReportRepository report) async {
  await tester.pumpWidget(
      buildTestApp(auth, FakeProfileRepository(), report: report));
  await tester.pumpAndSettle();
  await bukaTab(tester, 'Profil');
  await tester.tap(find.byKey(const Key('pengaturan')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('lapor-kendala')));
  await tester.pumpAndSettle();
}

String _teks(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(_deskripsi)).controller!.text;

void main() {
  late FakeAuthRepository auth;
  late FakeBugReportRepository report;

  setUp(() {
    auth = FakeAuthRepository(userId: 'u1');
    report = FakeBugReportRepository();
  });

  test('kAppVersion sama dengan pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    expect(line.substring('version:'.length).trim(), kAppVersion);
  });

  testWidgets('kategori bawaan bug; data ter-trim; kembali ke Pengaturan',
      (tester) async {
    await _buka(tester, auth, report);
    await tester.enterText(find.byKey(_deskripsi), '  $_isi  ');
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(report.calls, [
      (
        userId: 'u1',
        category: 'bug',
        description: _isi,
        appVersion: kAppVersion
      )
    ]);
    expect(find.byKey(_kirim), findsNothing);
    expect(find.byKey(const Key('lapor-kendala')), findsOneWidget);
    expect(find.text('Laporan terkirim. Terima kasih.'), findsOneWidget);
  });

  testWidgets('kategori yang dipilih ikut terkirim', (tester) async {
    await _buka(tester, auth, report);
    await tester.tap(find.byKey(const Key('kategori-akun')));
    await tester.pump();
    await tester.enterText(find.byKey(_deskripsi), _isi);
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(report.calls.single.category, 'akun');
  });

  testWidgets('9 karakter ditolak', (tester) async {
    await _buka(tester, auth, report);
    await tester.enterText(find.byKey(_deskripsi), '123456789');
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(report.calls, isEmpty);
    expect(find.text('Deskripsi minimal 10 karakter.'), findsOneWidget);
  });

  testWidgets('lebih dari 1000 karakter ditolak', (tester) async {
    await _buka(tester, auth, report);
    await tester.enterText(find.byKey(_deskripsi), 'a' * 1001);
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(report.calls, isEmpty);
    expect(find.text('Deskripsi maksimal 1000 karakter.'), findsOneWidget);
  });

  testWidgets('batas per jam: pesan Indonesia, teks tetap, tombol aktif',
      (tester) async {
    report.error = const PostgrestException(message: 'laporan_batas_jam');
    await _buka(tester, auth, report);
    await tester.enterText(find.byKey(_deskripsi), _isi);
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(find.text('Maksimal 3 laporan per jam. Coba lagi nanti.'),
        findsOneWidget);
    expect(_teks(tester), _isi);
    expect(tester.widget<FilledButton>(find.byKey(_kirim)).onPressed,
        isNotNull);
  });

  testWidgets('tombol nonaktif selama mengirim', (tester) async {
    report.gate = Completer<void>();
    await _buka(tester, auth, report);
    await tester.enterText(find.byKey(_deskripsi), _isi);
    await tester.tap(find.byKey(_kirim));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byKey(_kirim)).onPressed, isNull);
    report.gate!.complete();
    await tester.pumpAndSettle();
    expect(report.calls, hasLength(1));
  });

  testWidgets('keluar akun: layar ditinggalkan', (tester) async {
    await _buka(tester, auth, report);
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.byKey(_kirim), findsNothing);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('keluar akun saat kirim tertahan: tanpa exception',
      (tester) async {
    report.gate = Completer<void>();
    await _buka(tester, auth, report);
    await tester.enterText(find.byKey(_deskripsi), _isi);
    await tester.tap(find.byKey(_kirim));
    await tester.pump();
    await auth.signOut();
    await tester.pumpAndSettle();
    report.gate!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Masuk'), findsOneWidget);
  });
}

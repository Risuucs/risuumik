import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'fakes.dart';

const _simpan = Key('simpan-username');
const _foto = Key('ubah-foto');

Future<void> _buka(
  WidgetTester tester,
  FakeAuthRepository auth,
  FakeProfileRepository profil, {
  FakeAvatarPicker? picker,
  FakeAvatarRepository? avatar,
}) async {
  await tester.pumpWidget(
      buildTestApp(auth, profil, picker: picker, avatar: avatar));
  await tester.pumpAndSettle();
  await bukaTab(tester, 'Profil');
  await tester.ensureVisible(find.byKey(const Key('kelola-profil')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('kelola-profil')));
  await tester.pumpAndSettle();
}

Future<void> _simpanNama(WidgetTester tester, String nama) async {
  await tester.enterText(find.byKey(const Key('nama')), nama);
  await _ketukSimpan(tester);
}

Future<void> _ketukSimpan(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(_simpan));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(_simpan));
  await tester.pumpAndSettle();
}

Future<void> _ketukFoto(WidgetTester tester, {bool terapkan = true}) async {
  await tester.tap(find.byKey(_foto));
  await tester.pumpAndSettle();
  final tombol = find.byKey(Key(terapkan ? 'terapkan-crop' : 'batal-crop'));
  // Layar crop tidak muncul bila foto dibatalkan atau ditolak.
  if (tombol.evaluate().isEmpty) return;
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

Uint8List _png() => img.encodePng(img.Image(width: 30, height: 20));

void main() {
  testWidgets('nama kosong, spasi, 31 karakter, 31 emoji ditolak',
      (tester) async {
    final profil = FakeProfileRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    for (final nama in ['', '   ', 'a' * 31, '🐱' * 31]) {
      await _simpanNama(tester, nama);
      expect(find.text('Nama wajib 1-30 karakter.'), findsOneWidget);
    }
    expect(profil.updateCalls, isEmpty);
  });

  testWidgets('30 emoji diterima', (tester) async {
    final profil = FakeProfileRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _simpanNama(tester, '🐱' * 30);
    expect(profil.profiles['u1']!.username, '🐱' * 30);
  });

  testWidgets('nama di-trim, disimpan, tampil di Profil', (tester) async {
    final profil = FakeProfileRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _simpanNama(tester, '  Budi  ');
    expect(profil.updateCalls, [
      (column: 'username', userId: 'u1', value: 'Budi'),
      (column: 'handle', userId: 'u1', value: 'risuu'),
    ]);
    expect(find.text('Kelola Profil'), findsOneWidget); // tombol di Profil
    expect(find.byKey(_simpan), findsNothing);
    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('tombol simpan nonaktif selama menyimpan', (tester) async {
    final profil = FakeProfileRepository()..updateGate = Completer<void>();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    await tester.enterText(find.byKey(const Key('nama')), 'Budi');
    await tester.ensureVisible(find.byKey(_simpan));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_simpan));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byKey(_simpan)).onPressed, isNull);
    profil.updateGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('simpan gagal: pesan, nilai lama tetap', (tester) async {
    final profil = FakeProfileRepository()..updateError = Exception('x');
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    await _simpanNama(tester, 'Budi');
    expect(find.text('Terjadi kesalahan. Coba lagi.'), findsOneWidget);
    expect(profil.profiles['u1']!.username, 'risuu');
    expect(tester.widget<FilledButton>(find.byKey(_simpan)).onPressed,
        isNotNull);
  });

  testWidgets('username dikecilkan otomatis, tampil @handle #nomor',
      (tester) async {
    final profil = FakeProfileRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    await tester.enterText(find.byKey(const Key('username')), 'Risuu.R_1');
    expect(find.text('risuu.r_1'), findsOneWidget);
    await _ketukSimpan(tester);
    expect(profil.profiles['u1']!.handle, 'risuu.r_1');
    expect(find.text('@risuu.r_1 #4177353'), findsOneWidget);
  });

  testWidgets('username tidak sah ditolak', (tester) async {
    final profil = FakeProfileRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    for (final nilai in ['', 'ab', 'a' * 25, 'ada spasi', 'tanda-hubung']) {
      await tester.enterText(find.byKey(const Key('username')), nilai);
      await _ketukSimpan(tester);
      expect(find.textContaining('Username 3-24 karakter'), findsOneWidget,
          reason: nilai);
    }
    expect(profil.updateCalls, isEmpty);
  });

  testWidgets('username sudah dipakai (23505)', (tester) async {
    final profil = FakeProfileRepository()
      ..updateError =
          const PostgrestException(message: 'duplicate', code: '23505');
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil);
    await tester.enterText(find.byKey(const Key('username')), 'budi');
    await _ketukSimpan(tester);
    expect(find.text('Username sudah dipakai.'), findsOneWidget);
    expect(profil.profiles['u1']!.handle, 'risuu');
  });

  testWidgets('batal di layar crop: tidak ada perubahan', (tester) async {
    final profil = FakeProfileRepository();
    final avatar = FakeAvatarRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil,
        picker: FakeAvatarPicker(_png()), avatar: avatar);
    await _ketukFoto(tester, terapkan: false);
    expect(avatar.calls, isEmpty);
    expect(profil.updateCalls, isEmpty);
    expect(tester.widget<FilledButton>(find.byKey(_simpan)).onPressed,
        isNotNull);
  });

  testWidgets('foto: diunggah sebagai JPEG lalu URL disimpan', (tester) async {
    final profil = FakeProfileRepository();
    final avatar = FakeAvatarRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil,
        picker: FakeAvatarPicker(_png()), avatar: avatar);
    await _ketukFoto(tester);
    expect(avatar.calls.single.userId, 'u1');
    expect(avatar.calls.single.jpeg.sublist(0, 2), [0xFF, 0xD8]);
    expect(profil.updateCalls.single.column, 'avatar_url');
    expect(profil.updateCalls.single.value, contains('?v=1'));
    expect(find.text('Foto diperbarui.'), findsOneWidget);

    ScaffoldMessenger.of(tester.element(find.byKey(_foto))).clearSnackBars();
    await tester.pumpAndSettle();

    await _ketukFoto(tester);
    expect(profil.updateCalls.last.value, contains('?v=2'));
    expect(profil.profiles['u1']!.avatarUrl, contains('?v=2'));
  });

  testWidgets('foto dibatalkan: tidak ada panggilan', (tester) async {
    final profil = FakeProfileRepository();
    final avatar = FakeAvatarRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil,
        picker: FakeAvatarPicker(null), avatar: avatar);
    await _ketukFoto(tester);
    expect(avatar.calls, isEmpty);
    expect(profil.updateCalls, isEmpty);
  });

  testWidgets('format tidak didukung: pesan, tidak diunggah', (tester) async {
    final avatar = FakeAvatarRepository();
    await _buka(
        tester, FakeAuthRepository(userId: 'u1'), FakeProfileRepository(),
        picker: FakeAvatarPicker(Uint8List.fromList([1, 2, 3, 4])),
        avatar: avatar);
    await _ketukFoto(tester);
    expect(
        find.text(
            'Format foto tidak didukung. Pakai JPG, PNG, atau WebP.'),
        findsOneWidget);
    expect(avatar.calls, isEmpty);
  });

  testWidgets('unggah gagal: pesan jaringan, URL tidak disimpan',
      (tester) async {
    final profil = FakeProfileRepository();
    await _buka(tester, FakeAuthRepository(userId: 'u1'), profil,
        picker: FakeAvatarPicker(_png()),
        avatar: FakeAvatarRepository()
          ..error = const SocketException('offline'));
    await _ketukFoto(tester);
    expect(find.text('Tidak ada koneksi internet. Coba lagi.'), findsOneWidget);
    expect(profil.updateCalls, isEmpty);
  });

  testWidgets('keluar saat di layar ini: kembali ke Profil tamu',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'u1');
    await _buka(tester, auth, FakeProfileRepository());
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byKey(_simpan), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

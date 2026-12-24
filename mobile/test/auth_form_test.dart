import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

Future<void> bukaForm(WidgetTester tester, FakeAuthRepository auth,
    String tombol) async {
  await tester.pumpWidget(buildTestApp(auth, FakeProfileRepository()));
  await tester.pumpAndSettle();
  await bukaTab(tester, 'Profil');
  await tester.tap(find.widgetWithText(
      tombol == 'Masuk' ? FilledButton : OutlinedButton, tombol));
  await tester.pumpAndSettle();
}

Future<void> isi(WidgetTester tester, String key, String teks) =>
    tester.enterText(find.byKey(Key(key)), teks);

Future<void> kirim(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('submit')));
  await tester.pump();
}

Future<void> isiDaftar(WidgetTester tester,
    {String username = 'Risuu',
    String email = 'a@b.co',
    String password = 'abcdef'}) async {
  await isi(tester, 'username', username);
  await isi(tester, 'email', email);
  await isi(tester, 'password', password);
}

void main() {
  group('Daftar', () {
    testWidgets('form kosong menampilkan tiga pesan, repository tidak dipanggil',
        (tester) async {
      final auth = FakeAuthRepository();
      await bukaForm(tester, auth, 'Daftar');
      await kirim(tester);
      expect(find.text('Username wajib 1-30 karakter.'), findsOneWidget);
      expect(find.text('Email tidak valid.'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter.'), findsOneWidget);
      expect(auth.signUpCalls, isEmpty);
    });

    testWidgets('username 31 karakter dan hanya spasi ditolak', (tester) async {
      final auth = FakeAuthRepository();
      await bukaForm(tester, auth, 'Daftar');
      await isiDaftar(tester, username: 'a' * 31);
      await kirim(tester);
      expect(find.text('Username wajib 1-30 karakter.'), findsOneWidget);
      await isiDaftar(tester, username: '   ');
      await kirim(tester);
      expect(find.text('Username wajib 1-30 karakter.'), findsOneWidget);
      expect(auth.signUpCalls, isEmpty);
    });

    testWidgets('password 5 ditolak, 6 diterima', (tester) async {
      final auth = FakeAuthRepository();
      await bukaForm(tester, auth, 'Daftar');
      await isiDaftar(tester, password: 'abcde');
      await kirim(tester);
      expect(find.text('Password minimal 6 karakter.'), findsOneWidget);
      expect(auth.signUpCalls, isEmpty);
      await isi(tester, 'password', 'abcdef');
      await kirim(tester);
      await tester.pumpAndSettle();
      expect(auth.signUpCalls.length, 1);
    });

    testWidgets('username dan email di-trim; sukses pindah ke Profil',
        (tester) async {
      final auth = FakeAuthRepository();
      await bukaForm(tester, auth, 'Daftar');
      await isiDaftar(tester, username: '  Risuu  ', email: '  a@b.co ');
      await kirim(tester);
      await tester.pumpAndSettle();
      expect(auth.signUpCalls.single.username, 'Risuu');
      expect(auth.signUpCalls.single.email, 'a@b.co');
      expect(find.text('Keluar'), findsOneWidget);
    });

    testWidgets('tombol nonaktif selama proses', (tester) async {
      final auth = FakeAuthRepository()..gate = Completer<void>();
      await bukaForm(tester, auth, 'Daftar');
      await isiDaftar(tester);
      await kirim(tester);
      final tombol = tester.widget<FilledButton>(find.byKey(const Key('submit')));
      expect(tombol.onPressed, isNull);
      auth.gate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('email sudah dipakai menampilkan pesan', (tester) async {
      final auth = FakeAuthRepository()
        ..error = const AuthException('x', code: 'user_already_exists');
      await bukaForm(tester, auth, 'Daftar');
      await isiDaftar(tester);
      await kirim(tester);
      await tester.pumpAndSettle();
      expect(find.text('Email sudah terdaftar.'), findsOneWidget);
    });

    testWidgets('tanpa sesi: tampil pesan konfirmasi, tidak pindah',
        (tester) async {
      final auth = FakeAuthRepository()..signUpHasSession = false;
      await bukaForm(tester, auth, 'Daftar');
      await isiDaftar(tester);
      await kirim(tester);
      await tester.pumpAndSettle();
      expect(find.text('Akun dibuat. Cek email untuk konfirmasi, lalu masuk.'),
          findsOneWidget);
      expect(find.byKey(const Key('username')), findsOneWidget);
      expect(find.text('Keluar'), findsNothing);
    });
  });

  group('Masuk', () {
    testWidgets('password salah: pesan tampil, tetap di layar Masuk',
        (tester) async {
      final auth = FakeAuthRepository()
        ..error = const AuthException('x', code: 'invalid_credentials');
      await bukaForm(tester, auth, 'Masuk');
      await isi(tester, 'email', 'a@b.co');
      await isi(tester, 'password', 'salah1');
      await kirim(tester);
      await tester.pumpAndSettle();
      expect(find.text('Email atau password salah.'), findsOneWidget);
      expect(find.byKey(const Key('email')), findsOneWidget);
    });

    testWidgets('sukses pindah ke Profil', (tester) async {
      final auth = FakeAuthRepository();
      await bukaForm(tester, auth, 'Masuk');
      await isi(tester, 'email', ' a@b.co ');
      await isi(tester, 'password', 'abcdef');
      await kirim(tester);
      await tester.pumpAndSettle();
      expect(auth.signInCalls.single.email, 'a@b.co');
      expect(find.text('Keluar'), findsOneWidget);
    });
  });
}

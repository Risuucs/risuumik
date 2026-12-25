import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:risuumik/core/shell.dart';
import 'package:risuumik/features/chat/chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'fakes.dart';

final _now = DateTime.utc(2026, 12, 25, 2);
const _input = Key('chat-input');
const _kirim = Key('chat-kirim');

Future<void> _buka(WidgetTester tester, FakeAuthRepository auth,
    FakeChatRepository chat) async {
  await tester.pumpWidget(
      buildTestApp(auth, FakeProfileRepository(), chat: chat, now: _now));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(BottomBar))).push('/chat');
  await tester.pumpAndSettle();
}

String _teks(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(_input)).controller!.text;

void main() {
  late FakeAuthRepository auth;
  late FakeChatRepository chat;

  setUp(() {
    auth = FakeAuthRepository(userId: 'u1');
    chat = FakeChatRepository();
  });

  testWidgets('kosong lalu kirim pesan yang di-trim', (tester) async {
    await _buka(tester, auth, chat);
    expect(find.text('Belum ada pesan. Mulai obrolan.'), findsOneWidget);
    await tester.enterText(find.byKey(_input), '  halo  ');
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(chat.sendCalls, [(userId: 'u1', content: 'halo')]);
    expect(_teks(tester), '');
  });

  testWidgets('pesan kosong tidak dikirim', (tester) async {
    await _buka(tester, auth, chat);
    await tester.enterText(find.byKey(_input), '   ');
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(chat.sendCalls, isEmpty);
    expect(find.text('Pesan tidak boleh kosong.'), findsOneWidget);
  });

  testWidgets('gagal kirim: teks tetap, tombol aktif', (tester) async {
    chat.sendError = const PostgrestException(message: 'chat_terlalu_cepat');
    await _buka(tester, auth, chat);
    await tester.enterText(find.byKey(_input), 'halo');
    await tester.tap(find.byKey(_kirim));
    await tester.pumpAndSettle();
    expect(_teks(tester), 'halo');
    expect(find.text('Terlalu cepat. Tunggu 3 detik.'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byKey(_kirim)).onPressed, isNotNull);
  });

  testWidgets('hapus pesan sendiri; pesan orang lain tanpa menu',
      (tester) async {
    chat.messages.addAll([pesan('m1', 1), pesan('m2', 2, userId: 'u1')]);
    await _buka(tester, auth, chat);
    await tester.longPress(find.text('isi m1'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pesan ini?'), findsNothing);

    await tester.longPress(find.text('isi m2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(chat.deleteCalls, ['m2']);
    expect(find.text('isi m2'), findsNothing);
    expect(find.text('isi m1'), findsOneWidget);
  });

  testWidgets('pesan masuk tampil sekali', (tester) async {
    await _buka(tester, auth, chat);
    chat.messages.add(pesan('m2', 2));
    chat.emit(const ChatInserted('m2'));
    chat.emit(const ChatInserted('m2'));
    await tester.pumpAndSettle();
    expect(find.text('isi m2'), findsOneWidget);
  });

  testWidgets('gagal muat lalu coba lagi', (tester) async {
    chat.fetchError = StateError('putus');
    chat.messages.add(pesan('m1', 1));
    await _buka(tester, auth, chat);
    expect(find.text('Coba lagi'), findsOneWidget);
    chat.fetchError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('isi m1'), findsOneWidget);
  });

  testWidgets('gagal muat, coba lagi, lalu pesan masuk tetap tampil',
      (tester) async {
    chat.fetchError = StateError('putus');
    await _buka(tester, auth, chat);
    chat.fetchError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    chat.messages.add(pesan('m2', 2));
    chat.emit(const ChatInserted('m2'));
    await tester.pumpAndSettle();
    expect(find.text('isi m2'), findsOneWidget);
  });

  testWidgets('keluar akun meninggalkan chat', (tester) async {
    chat.messages.add(pesan('m1', 1));
    await _buka(tester, auth, chat);
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.text('isi m1'), findsNothing);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('ganti akun saat kirim masih berjalan', (tester) async {
    chat.sendGate = Completer<void>();
    await _buka(tester, auth, chat);
    await tester.enterText(find.byKey(_input), 'halo');
    await tester.tap(find.byKey(_kirim));
    await tester.pump();
    auth.userIdOnAuth = 'u2';
    await auth.signIn(email: 'b@c.id', password: 'rahasia');
    await tester.pumpAndSettle();
    chat.sendGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(_input), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

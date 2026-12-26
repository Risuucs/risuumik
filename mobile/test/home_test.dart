import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/chat/chat_message.dart';

import 'fakes.dart';

final _now = DateTime.utc(2026, 12, 25, 2);
const _baris = Key('baris-chat');
const _badge = Key('badge-chat');

Future<void> _buka(
  WidgetTester tester,
  FakeAuthRepository auth,
  FakeChatRepository chat, {
  FakeProfileRepository? profile,
  FakeChatReadStore? store,
}) async {
  await tester.pumpWidget(buildTestApp(
      auth, profile ?? FakeProfileRepository(),
      chat: chat, readStore: store, now: _now));
  await tester.pumpAndSettle();
}

void main() {
  late FakeAuthRepository auth;
  late FakeChatRepository chat;

  setUp(() {
    auth = FakeAuthRepository(userId: 'u1');
    chat = FakeChatRepository();
  });

  testWidgets('login: header akun dan pratinjau pesan terbaru',
      (tester) async {
    chat.messages.addAll([pesan('m1', 1), pesan('m2', 2)]);
    await _buka(tester, auth, chat);
    expect(find.text('risuu'), findsOneWidget);
    expect(find.text('Lvl. 1'), findsOneWidget);
    expect(find.text('0 / 500'), findsOneWidget);
    expect(find.text('Global'), findsOneWidget);
    expect(find.textContaining('isi m2'), findsOneWidget);
    expect(find.textContaining('isi m1'), findsNothing);
    expect(find.byKey(_badge), findsNothing);
    expect(find.text('Belum ada komik'), findsOneWidget);
  });

  testWidgets('badge 9+ untuk 12 pesan; dibuka lalu kembali, badge hilang',
      (tester) async {
    for (var i = 1; i <= 12; i++) {
      chat.messages.add(pesan('m$i', i));
    }
    final store = FakeChatReadStore()
      ..values['u1'] = DateTime.utc(2026, 12, 25);
    await _buka(tester, auth, chat, store: store);
    expect(find.descendant(of: find.byKey(_badge), matching: find.text('9+')),
        findsOneWidget);

    await tester.tap(find.byKey(_baris));
    await tester.pumpAndSettle();
    expect(find.text('Global Chat'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(_badge), findsNothing);
  });

  testWidgets('Terakhir Dibaca tampil bila ada riwayat', (tester) async {
    await tester.pumpWidget(buildTestApp(
      auth,
      FakeProfileRepository(),
      chat: chat,
      now: _now,
      comic: FakeComicRepository(const [
        (
          sourceId: 'x',
          slug: 's',
          title: 'Judul Uji',
          cover: null,
          chapterSlug: 'c1',
          chapterTitle: 'Chapter 1',
          page: 2,
          totalPages: 10,
        ),
      ]),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Terakhir Dibaca'), findsOneWidget);
    expect(find.text('Judul Uji'), findsOneWidget);
  });

  testWidgets('cari di Beranda membuka Explore dengan kata yang sama',
      (tester) async {
    await tester.pumpWidget(buildTestApp(
      auth,
      FakeProfileRepository(),
      chat: chat,
      now: _now,
      // Tanpa sumber aktif supaya Explore tidak memanggil jaringan.
      sourceStore: FakeSourceStore()..disabled.add('mangadex'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Terakhir Dibaca'), findsNothing);
    await tester.enterText(find.byKey(const Key('cari-beranda')), 'naga');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Katalog Lintas Sumber'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'naga'), findsOneWidget);
  });

  testWidgets('tanpa pesan: teks kosong dan komik kosong', (tester) async {
    await _buka(tester, auth, chat);
    expect(find.text('Belum ada pesan. Mulai obrolan.'), findsOneWidget);
    expect(find.text('Belum ada komik'), findsOneWidget);
  });

  testWidgets('tamu: ajakan masuk, chat tidak dimuat', (tester) async {
    await _buka(tester, FakeAuthRepository(), chat);
    expect(find.byKey(_baris), findsNothing);
    expect(find.text('Belum ada komik'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ajakan-masuk')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(chat.fetchCalls, 0);
  });

  testWidgets('gagal memuat profil tidak mengganggu pratinjau chat',
      (tester) async {
    chat.messages.add(pesan('m1', 1));
    final profile = FakeProfileRepository()..error = StateError('putus');
    await _buka(tester, auth, chat, profile: profile);
    expect(find.text('Gagal memuat profil.'), findsOneWidget);
    expect(find.textContaining('isi m1'), findsOneWidget);
    profile.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('risuu'), findsOneWidget);
  });

  testWidgets('gagal memuat chat tidak mengganggu header', (tester) async {
    chat.fetchError = StateError('putus');
    await _buka(tester, auth, chat);
    expect(find.text('Gagal memuat chat.'), findsOneWidget);
    expect(find.text('risuu'), findsOneWidget);
    chat.fetchError = null;
    chat.messages.add(pesan('m1', 1));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('isi m1'), findsOneWidget);
  });

  testWidgets('ganti akun: header akun lama hilang', (tester) async {
    await _buka(tester, auth, chat);
    expect(find.text('risuu'), findsOneWidget);
    await auth.signOut();
    auth.userIdOnAuth = 'u2';
    await auth.signIn(email: 'b@x.id', password: 'rahasia123');
    await tester.pumpAndSettle();
    expect(find.text('risuu'), findsNothing);
    expect(find.text('budi'), findsOneWidget);
    expect(find.text('Lvl. 2'), findsOneWidget);
  });

  testWidgets('pesan multi-baris menjadi satu baris pratinjau',
      (tester) async {
    chat.messages.add(ChatMessage(
      id: 'm1',
      userId: 'u2',
      content: 'baris satu\n\nbaris   dua',
      createdAt: DateTime.utc(2026, 12, 25, 1, 1),
      author: const ChatAuthor(username: 'budi'),
    ));
    await _buka(tester, auth, chat);
    expect(find.text('budi: baris satu baris dua'), findsOneWidget);
  });
}

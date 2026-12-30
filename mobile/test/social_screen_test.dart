import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:risuumik/core/shell.dart';
import 'package:risuumik/features/social/social.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'fakes.dart';

Member _member(String id, {bool iFollow = false, bool followsMe = false}) =>
    Member(
      id: id,
      username: 'nama $id',
      handle: 'h_$id',
      tagCode: '#7',
      iFollow: iFollow,
      followsMe: followsMe,
    );

PublicProfile _profile(Member member) => PublicProfile(
      member: member,
      exp: 140,
      createdAt: DateTime.utc(2026, 12, 20),
      followers: 2,
      following: 1,
      friends: 0,
    );

Future<void> _buka(WidgetTester tester, FakeSocialRepository social,
    String location, {String? userId = 'u1'}) async {
  await tester.pumpWidget(buildTestApp(
      FakeAuthRepository(userId: userId), FakeProfileRepository(),
      social: social, now: DateTime.utc(2026, 12, 25)));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(BottomBar))).push(location);
  await tester.pumpAndSettle();
}

Future<void> _ketuk(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const _tombol = Key('ikuti-x');

void main() {
  testWidgets('tab Komunitas membuka halaman Komunitas; tamu diajak masuk',
      (tester) async {
    await tester.pumpWidget(
        buildTestApp(FakeAuthRepository(), FakeProfileRepository()));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Komunitas');
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('Info'), findsOneWidget);
    expect(find.text('Obrolan'), findsOneWidget);
    expect(find.text('Ulasan'), findsOneWidget);
    expect(find.text('Cari Member'), findsOneWidget);
    await _ketuk(tester, find.text('Obrolan'));
    expect(find.text('Masuk untuk ikut obrolan.'), findsOneWidget);
  });

  testWidgets('nomor tidak sah atau tidak ada: tidak ditemukan',
      (tester) async {
    final social = FakeSocialRepository();
    await _buka(tester, social, '/u/007');
    expect(find.text('Profil tidak ditemukan'), findsOneWidget);
    expect(social.profileCalls, isEmpty);

    GoRouter.of(tester.element(find.text('Profil tidak ditemukan')))
        .push('/u/99');
    await tester.pumpAndSettle();
    expect(find.text('Profil tidak ditemukan'), findsOneWidget);
    expect(social.profileCalls, contains(99));
  });

  testWidgets('profil publik: identitas, angka, statistik, ikuti',
      (tester) async {
    final social = FakeSocialRepository()
      ..profiles[7] = _profile(_member('x', followsMe: true));
    await _buka(tester, social, '/u/7');
    expect(find.text('@h_x #7'), findsOneWidget);
    expect(find.text('EXP 40 / 100'), findsOneWidget);
    expect(find.text('Pengikut'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('Ikuti Balik'), findsOneWidget);

    await _ketuk(tester, find.byKey(_tombol));
    expect(social.followCalls, [(action: 'follow', from: 'u1', to: 'x')]);
  });

  testWidgets('tamu dan profil sendiri', (tester) async {
    final social = FakeSocialRepository()
      ..profiles[7] = _profile(_member('x'));
    await _buka(tester, social, '/u/7', userId: null);
    expect(find.text('Masuk untuk mengikuti'), findsOneWidget);
    expect(find.byKey(_tombol), findsNothing);
  });

  testWidgets('profil sendiri: Edit profil', (tester) async {
    final social = FakeSocialRepository()
      ..profiles[7] = _profile(_member('u1'));
    await _buka(tester, social, '/u/7');
    expect(find.text('Edit profil'), findsOneWidget);
  });

  testWidgets('berhenti berteman minta konfirmasi', (tester) async {
    final social = FakeSocialRepository()
      ..profiles[7] =
          _profile(_member('x', iFollow: true, followsMe: true));
    await _buka(tester, social, '/u/7');
    await _ketuk(tester, find.byKey(_tombol));
    await _ketuk(tester, find.text('Batal'));
    expect(social.followCalls, isEmpty);

    await _ketuk(tester, find.byKey(_tombol));
    await _ketuk(tester, find.byKey(const Key('hapus-teman')));
    expect(social.followCalls.single.action, 'unfollow');
  });

  testWidgets('23505 berhasil; terlalu sering diberi pesan', (tester) async {
    final social = FakeSocialRepository()
      ..members = [_member('x')]
      ..followFailure =
          const PostgrestException(message: 'duplicate', code: '23505');
    await _buka(tester, social, '/komunitas');
    await _ketuk(tester, find.text('Cari Member'));
    await tester.enterText(find.byKey(const Key('cari-member')), 'nama');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await _ketuk(tester, find.byKey(_tombol));
    expect(find.text('Mengikuti'), findsOneWidget);

    social.followFailure =
        const PostgrestException(message: 'ikuti_terlalu_sering');
    await _ketuk(tester, find.byKey(_tombol));
    expect(find.textContaining('Terlalu sering'), findsOneWidget);
    expect(find.text('Mengikuti'), findsOneWidget);
  });

  testWidgets('cari: debounce 300 ms dan balasan lama diabaikan',
      (tester) async {
    final lama = Completer<List<Member>>();
    final social = FakeSocialRepository()
      ..onSearch = (query) => query == 'ab'
          ? lama.future
          : Future.value([_member('baru')]);
    await _buka(tester, social, '/komunitas');
    await _ketuk(tester, find.text('Cari Member'));

    final input = find.byKey(const Key('cari-member'));
    await tester.enterText(input, 'a');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(input, 'ab');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(input, 'abc');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(social.searchCalls, ['ab', 'abc']);

    lama.complete([_member('lama')]);
    await tester.pumpAndSettle();
    expect(find.text('nama baru'), findsOneWidget);
    expect(find.text('nama lama'), findsNothing);
  });

  testWidgets('daftar koneksi: 50 per halaman, Muat lagi', (tester) async {
    final social = FakeSocialRepository()
      ..profiles[7] = _profile(_member('x'))
      ..members = [for (var i = 0; i < 60; i++) _member('m$i')];
    await _buka(tester, social, '/u/7');
    await _ketuk(tester, find.byKey(const Key('koneksi-followers')));
    expect(find.text('nama m49'), findsOneWidget);
    expect(find.text('nama m50'), findsNothing);

    await _ketuk(tester, find.byKey(const Key('muat-lagi')));
    expect(find.text('nama m59'), findsOneWidget);
    expect(find.byKey(const Key('muat-lagi')), findsNothing);
    expect(social.connectionCalls, [
      (kind: ConnectionKind.followers, offset: 0),
      (kind: ConnectionKind.followers, offset: 50),
    ]);
  });

  testWidgets('nama di chat membuka profil publik', (tester) async {
    final chat = FakeChatRepository()
      ..messages.add(pesanBernomor('m1', '#7'));
    final social = FakeSocialRepository()
      ..profiles[7] = _profile(_member('x'));
    await tester.pumpWidget(buildTestApp(
        FakeAuthRepository(userId: 'u1'), FakeProfileRepository(),
        chat: chat, social: social, now: DateTime.utc(2026, 12, 25, 2)));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(BottomBar))).push('/chat');
    await tester.pumpAndSettle();
    await _ketuk(tester, find.byKey(const Key('nama-m1')));
    expect(find.text('Profil Member'), findsOneWidget);
    expect(social.profileCalls, contains(7));
  });
}

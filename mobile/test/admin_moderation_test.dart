import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:risuumik/core/shell.dart';
import 'package:risuumik/features/moderation/ban_rules.dart';
import 'package:risuumik/features/moderation/moderation_repository.dart';
import 'package:risuumik/features/profile/profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'fakes.dart';

final _now = DateTime.utc(2026, 12, 29, 10);

final _devProfile = Profile(
  username: 'admin',
  handle: 'admin',
  tagCode: '#0000001',
  avatarUrl: null,
  exp: 5000,
  level: 51,
  streakDays: 10,
  petName: 'Byte',
  petLevel: 2,
  petExp: 500,
  createdAt: DateTime.utc(2026, 1, 1),
  isDeveloper: true,
);

const _userB = AdminUser(
  id: 'u2',
  username: 'budi',
  handle: 'budi',
  tagCode: '#1234567',
  avatarUrl: null,
  exp: 500,
  level: 6,
  isDeveloper: false,
  isBanned: false,
  bannedUntil: null,
  banReason: null,
);

void main() {
  testWidgets('non-developer tidak melihat tombol Panel Admin dan ditolak di /admin',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository(),
        now: _now,
      ),
    );
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    expect(find.byKey(const Key('panel-admin')), findsNothing);

    GoRouter.of(tester.element(find.byType(BottomBar))).push('/admin');
    await tester.pumpAndSettle();
    expect(
      find.text('Akses ditolak. Halaman ini khusus Developer.'),
      findsOneWidget,
    );
  });

  testWidgets('BanNoticeCard tampil di Profil saat akun diblokir',
      (tester) async {
    final mod = FakeModerationRepository()
      ..banStatus = BanStatus(
        until: _now.add(const Duration(hours: 2)),
        reason: 'Spam',
      );
    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository(),
        moderation: mod,
        now: _now,
      ),
    );
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');

    expect(find.byKey(const Key('ban-notice')), findsOneWidget);
    expect(find.text('Akun Diblokir'), findsOneWidget);
    expect(find.text('Sisa 2 jam'), findsOneWidget);
    expect(find.textContaining('Spam'), findsOneWidget);
  });

  testWidgets('chat menampilkan popup blokir dan menjaga ketikan user',
      (tester) async {
    final mod = FakeModerationRepository()
      ..banStatus = BanStatus(
        until: _now.add(const Duration(minutes: 30)),
        reason: 'Kata kasar',
      );
    final chat = FakeChatRepository()
      ..sendError = const PostgrestException(message: 'akun_diblokir');
    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository(),
        chat: chat,
        moderation: mod,
        now: _now,
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(BottomBar))).push('/chat');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ban-hint')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('chat-input')), 'drafku');
    await tester.tap(find.byKey(const Key('chat-kirim')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('banned-dialog')), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    final text = tester
        .widget<TextField>(find.byKey(const Key('chat-input')))
        .controller!
        .text;
    expect(text, 'drafku');
  });

  testWidgets('developer dapat menghapus pesan orang lain lewat konfirmasi',
      (tester) async {
    final mod = FakeModerationRepository();
    final chat = FakeChatRepository()..messages.add(pesan('m1', 1));
    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository({'u1': _devProfile, 'u2': profilB}),
        chat: chat,
        moderation: mod,
        now: _now,
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(BottomBar))).push('/chat');
    await tester.pumpAndSettle();

    await tester.longPress(find.text('isi m1'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pesan pengguna lain?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(mod.deletedMessages, ['m1']);
    expect(find.text('isi m1'), findsNothing);
  });

  testWidgets('Panel Admin: ubah EXP, blokir dengan konfirmasi, dan lihat log',
      (tester) async {
    final mod = FakeModerationRepository()
      ..users = [_userB]
      ..logs = [
        ModerationLog(
          id: 1,
          action: 'ban_user',
          amount: 24,
          refId: null,
          reason: 'Spam',
          createdAt: _now,
          actorName: 'admin',
          targetName: 'budi',
        ),
      ];
    await tester.pumpWidget(
      buildTestApp(
        FakeAuthRepository(userId: 'u1'),
        FakeProfileRepository({'u1': _devProfile, 'u2': profilB}),
        moderation: mod,
        now: _now,
      ),
    );
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Profil');
    await tester.tap(find.byKey(const Key('panel-admin')));
    await tester.pumpAndSettle();

    expect(find.text('Panel Admin'), findsOneWidget);
    expect(find.text('budi'), findsOneWidget);

    await tester.tap(find.byKey(const Key('atur-exp-u2')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('exp-amount')), '250');
    await tester.pump();
    await tester.tap(find.byKey(const Key('exp-simpan')));
    await tester.pumpAndSettle();
    expect(mod.expCalls.single.delta, 250);
    expect(find.text('EXP budi diubah +250.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('blokir-u2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ban-kirim')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-confirm-ok')));
    await tester.pumpAndSettle();
    expect(mod.banCalls.single.hours, 24);
    expect(find.text('budi diblokir (24 Jam).'), findsOneWidget);

    await tester.tap(find.text('Log Moderasi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('memblokir'), findsOneWidget);
    expect(find.textContaining('Alasan: Spam'), findsOneWidget);
  });
}

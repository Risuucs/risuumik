import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/wib.dart';
import 'package:risuumik/features/chat/chat_controller.dart';
import 'package:risuumik/features/chat/chat_messages.dart';
import 'package:risuumik/features/chat/chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeChatRepository repo;
  late FakeChatReadStore store;

  ProviderContainer buat() {
    final container = ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        chatRepositoryProvider.overrideWithValue(repo),
        chatReadStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    container.listen(chatProvider('u1'), (previous, next) {});
    return container;
  }

  List<String> ids(ProviderContainer c) =>
      [for (final m in c.read(chatProvider('u1')).value ?? []) m.id];

  setUp(() {
    repo = FakeChatRepository();
    store = FakeChatReadStore();
  });

  test('event saat muat awal tidak hilang dan tidak dobel', () async {
    repo.messages.add(pesan('m1', 1));
    repo.fetchGate = Completer<void>();
    final c = buat();
    await pumpEventQueue();
    repo.messages.add(pesan('m2', 2));
    repo.emit(const ChatInserted('m2'));
    repo.emit(const ChatInserted('m2'));
    await pumpEventQueue();
    repo.fetchGate!.complete();
    await pumpEventQueue();
    expect(ids(c), ['m1', 'm2']);
  });

  test('hapus saat muat tidak hidup lagi', () async {
    repo.messages.add(pesan('m1', 1));
    repo.fetchGate = Completer<void>();
    final c = buat();
    await pumpEventQueue();
    repo.emit(const ChatDeleted('m1'));
    await pumpEventQueue();
    repo.fetchGate!.complete();
    await pumpEventQueue();
    expect(c.read(chatProvider('u1')).hasValue, isTrue);
    expect(ids(c), isEmpty);
  });

  test('resync memuat ulang, gagal mempertahankan data', () async {
    repo.messages.add(pesan('m1', 1));
    final c = buat();
    await pumpEventQueue();
    repo.messages
      ..clear()
      ..add(pesan('m2', 2));
    repo.emit(const ChatResynced());
    await pumpEventQueue();
    expect(ids(c), ['m2']);

    repo.fetchError = StateError('putus');
    repo.emit(const ChatResynced());
    await pumpEventQueue();
    expect(ids(c), ['m2']);
  });

  test('daftar dibatasi 50', () async {
    repo.messages.addAll([for (var i = 0; i < 60; i++) pesan('m$i', i)]);
    final c = buat();
    await pumpEventQueue();
    expect(ids(c).length, 50);
    expect(ids(c).first, 'm10');
    expect(ids(c).last, 'm59');
  });

  group('badge', () {
    Future<ProviderContainer> denganBadge() async {
      final c = buat();
      c.listen(unreadProvider('u1'), (previous, next) {});
      await pumpEventQueue();
      return c;
    }

    test('pemakaian pertama 0 dan titik awal = pesan terbaru', () async {
      repo.messages.addAll([pesan('m1', 1), pesan('m2', 2)]);
      final c = await denganBadge();
      expect(c.read(unreadProvider('u1')), 0);
      expect(store.values['u1'], pesan('m2', 2).createdAt);
    });

    test('chat kosong: titik awal epoch', () async {
      await denganBadge();
      expect(store.values['u1'], DateTime.utc(1970));
    });

    test('hanya pesan orang lain dihitung; mark mengosongkan', () async {
      store.values['u1'] = DateTime.utc(1970);
      repo.messages.addAll([
        for (var i = 0; i < 12; i++) pesan('m$i', i),
        pesan('saya', 20, userId: 'u1'),
      ]);
      final c = await denganBadge();
      expect(c.read(unreadProvider('u1')), 12);
      await c.read(chatLastReadProvider('u1').notifier).mark();
      await pumpEventQueue();
      expect(c.read(unreadProvider('u1')), 0);
    });
  });

  test('safeAvatarUrl hanya menerima bucket avatars project ini', () {
    const base = 'https://abc.supabase.co';
    const benar = '$base/storage/v1/object/public/avatars/u1/avatar.jpg?v=1';
    expect(safeAvatarUrl(benar, base), benar);
    for (final url in [
      null,
      'http://abc.supabase.co/storage/v1/object/public/avatars/u1/a.jpg',
      'https://abc.supabase.co.evil.com/storage/v1/object/public/avatars/a.jpg',
      '$base/storage/v1/object/public/lain/a.jpg',
      '$base/storage/v1/object/public/avatars/../x/a.jpg',
      '$base/storage/v1/object/public/avatars/%2e%2e/x/a.jpg',
      '$base/storage/v1/object/public/avatars/%2E%2E/x/a.jpg',
      '$base/storage/v1/object/public/avatars/x%2fa.jpg',
      '$base/storage/v1/object/public/avatars/x\\a.jpg',
      'https://user@abc.supabase.co/storage/v1/object/public/avatars/a.jpg',
      'https://abc.supabase.co:8443/storage/v1/object/public/avatars/a.jpg',
    ]) {
      expect(safeAvatarUrl(url, base), isNull, reason: '$url');
    }
  });

  test('validateChat menghitung per rune', () {
    expect(validateChat('\n\t '), isNotNull);
    expect(validateChat('😀' * 500), isNull);
    expect(validateChat('😀' * 501), isNotNull);
  });

  test('pesan error batas', () {
    expect(
        chatErrorMessage(
            const PostgrestException(message: 'chat_batas_menit')),
        'Maksimal 20 pesan per menit.');
  });

  test('formatChatTime menurut hari WIB', () {
    final dibuat = DateTime.utc(2026, 12, 24, 16, 59); // 23:59 WIB
    expect(formatChatTime(dibuat, DateTime.utc(2026, 12, 24, 16, 59)), '23:59');
    expect(formatChatTime(dibuat, DateTime.utc(2026, 12, 24, 17, 1)),
        '24 Des 23:59');
  });
}

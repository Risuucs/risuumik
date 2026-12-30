import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_messages.dart';
import 'chat_message.dart';
import 'chat_read_store.dart';
import 'chat_repository.dart';
import 'supabase_chat_repository.dart';

/// Di-override di `main` dan di tes.
final chatRepositoryProvider = Provider<ChatRepository>(
    (ref) => throw UnimplementedError('chatRepositoryProvider'));

/// Di-override di `main` dan di tes.
final chatReadStoreProvider = Provider<ChatReadStore>(
    (ref) => throw UnimplementedError('chatReadStoreProvider'));

/// Di-override di `main` dan di tes; dipakai menyaring URL avatar.
final supabaseUrlProvider = Provider<String>(
    (ref) => throw UnimplementedError('supabaseUrlProvider'));

/// Dipakai bersama Beranda dan layar chat, jadi langganannya hanya satu.
final chatProvider = AsyncNotifierProvider.autoDispose
    .family<ChatController, List<ChatMessage>, String>(ChatController.new);

class ChatController extends AsyncNotifier<List<ChatMessage>> {
  ChatController(this.userId);

  final String userId;

  final _items = <String, ChatMessage>{};
  final _deleted = <String>{};
  Future<void> _queue = Future<void>.value();
  bool _ready = false;

  @override
  Future<List<ChatMessage>> build() async {
    ref.watch(chatRepositoryProvider);
    _items.clear();
    _deleted.clear();
    _ready = false;
    // Berlangganan sebelum memuat agar tidak ada kejadian yang terlewat.
    final subscription = ref
        .read(chatRepositoryProvider)
        .events()
        .listen(_onEvent, onError: (Object error) {});
    ref.onDispose(subscription.cancel);
    final lifecycle = AppLifecycleListener(onResume: reload);
    ref.onDispose(lifecycle.dispose);
    await _load();
    _ready = true;
    return _sorted();
  }

  /// Muat ulang. Bila gagal, data lama tetap tampil.
  Future<void> reload() async {
    try {
      await _load();
      _ready = true;
      if (ref.mounted) state = AsyncData(_sorted());
    } catch (error, stack) {
      if (ref.mounted && !state.hasValue) state = AsyncError(error, stack);
    }
  }

  Future<void> send(String content, {String? replyToId}) async {
    final repo = ref.read(chatRepositoryProvider);
    final trimmed = content.trim();
    if (replyToId != null && repo is SupabaseChatRepository) {
      await repo
          .sendWithReply(userId, trimmed, replyToId: replyToId)
          .timeout(kRequestTimeout);
    } else {
      await repo.send(userId, trimmed).timeout(kRequestTimeout);
    }
    if (ref.mounted) reload();
  }

  Future<void> delete(String id) async {
    await ref.read(chatRepositoryProvider).delete(id).timeout(kRequestTimeout);
    if (ref.mounted) await _onEvent(ChatDeleted(id));
  }

  /// Hapus pesan dari daftar lokal (mis. setelah `admin_delete_message`).
  Future<void> removeLocal(String id) => _onEvent(ChatDeleted(id));

  /// Pemuatan diantrekan agar hasil lama tidak menimpa hasil baru.
  Future<void> _load() {
    final next = _queue.catchError((Object error) {}).then((_) => _fetch());
    _queue = next;
    return next;
  }

  Future<void> _fetch() async {
    if (!ref.mounted) return;
    final before = _items.keys.toSet();
    final rows = await ref
        .read(chatRepositoryProvider)
        .fetchRecent()
        .timeout(kRequestTimeout);
    // Yang masuk selama memuat tetap disimpan.
    _items.removeWhere((id, message) => before.contains(id));
    for (final message in rows) {
      if (!_deleted.contains(message.id)) _items[message.id] = message;
    }
  }

  Future<void> _onEvent(ChatEvent event) async {
    switch (event) {
      case ChatInserted(:final id):
        if (_deleted.contains(id) || _items.containsKey(id)) return;
        final ChatMessage? message;
        try {
          message = await ref
              .read(chatRepositoryProvider)
              .fetchById(id)
              .timeout(kRequestTimeout);
        } catch (_) {
          return; // Tertangkap pada muat ulang berikutnya.
        }
        if (message == null || _deleted.contains(id)) return;
        _items[id] = message;
        await _emit();
      case ChatDeleted(:final id):
        _deleted.add(id);
        _items.remove(id);
        await _emit();
      case ChatResynced():
        await reload();
    }
  }

  Future<void> _emit() async {
    if (!ref.mounted) return;
    if (!_ready) {
      try {
        await future; // Tunggu pemuatan awal.
      } catch (_) {
        return;
      }
    }
    if (ref.mounted) state = AsyncData(_sorted());
  }

  List<ChatMessage> _sorted() {
    final list = _items.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (list.length <= kChatLimit) return list;
    return list.sublist(list.length - kChatLimit);
  }
}

/// Batas "sudah dibaca" per akun.
final chatLastReadProvider = AsyncNotifierProvider.autoDispose
    .family<ChatLastReadController, DateTime, String>(
        ChatLastReadController.new);

class ChatLastReadController extends AsyncNotifier<DateTime> {
  ChatLastReadController(this.userId);

  final String userId;

  @override
  Future<DateTime> build() async {
    final store = ref.watch(chatReadStoreProvider);
    final saved = await store.lastRead(userId);
    if (saved != null) return saved;
    // Pemakaian pertama: tanpa badge, mulai dari pesan terbaru saat ini.
    // Dipantau hanya di jalur ini, agar pesan baru tidak memicu bangun ulang
    // setelah titik awal tersimpan.
    final list = await ref.watch(chatProvider(userId).future);
    final start = list.isEmpty ? DateTime.utc(1970) : list.last.createdAt;
    await store.setLastRead(userId, start);
    return start;
  }

  Future<void> mark() async {
    final list = ref.read(chatProvider(userId)).value;
    if (list == null || list.isEmpty) return;
    final latest = list.last.createdAt;
    final store = ref.read(chatReadStoreProvider);
    final current = await store.lastRead(userId);
    if (current != null && !latest.isAfter(current)) return;
    await store.setLastRead(userId, latest);
    if (ref.mounted) state = AsyncData(latest);
  }
}

/// Jumlah pesan orang lain yang belum dibaca.
final unreadProvider = Provider.autoDispose.family<int, String>((ref, userId) {
  final messages = ref.watch(chatProvider(userId)).value ?? const [];
  final since = ref.watch(chatLastReadProvider(userId)).value;
  if (since == null) return 0;
  return messages
      .where((m) => m.userId != userId && m.createdAt.isAfter(since))
      .length;
});

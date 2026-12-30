import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_message.dart';
import 'chat_repository.dart';

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client);

  final SupabaseClient _client;
  var _channelNumber = 0;

  static const _table = 'global_messages';
  static const _columns =
      'id, user_id, content, created_at, reply_to_id, is_pinned, $kAuthorColumns';

  @override
  Future<List<ChatMessage>> fetchRecent() async {
    final rows = await _client
        .from(_table)
        .select(_columns)
        .order('created_at', ascending: false)
        .limit(kChatLimit);
    return rows.reversed.map(ChatMessage.fromMap).toList();
  }

  @override
  Future<ChatMessage?> fetchById(String id) async {
    final row =
        await _client.from(_table).select(_columns).eq('id', id).maybeSingle();
    return row == null ? null : ChatMessage.fromMap(row);
  }

  @override
  Stream<ChatEvent> events() {
    late final StreamController<ChatEvent> controller;
    RealtimeChannel? channel;
    controller = StreamController<ChatEvent>(
      onListen: () {
        channel = _client
            .channel('global-chat-${_channelNumber++}')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: _table,
              callback: (payload) {
                // Kejadian hapus hanya membawa `id`.
                if (payload.eventType == PostgresChangeEvent.insert) {
                  final id = payload.newRecord['id'] as String?;
                  if (id != null) controller.add(ChatInserted(id));
                } else if (payload.eventType == PostgresChangeEvent.delete) {
                  final id = payload.oldRecord['id'] as String?;
                  if (id != null) controller.add(ChatDeleted(id));
                }
              },
            )
            .subscribe((status, error) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            controller.add(const ChatResynced());
          }
        });
      },
      onCancel: () async {
        final current = channel;
        if (current != null) await _client.removeChannel(current);
      },
    );
    return controller.stream;
  }

  @override
  Future<void> send(String userId, String content) async {
    await sendWithReply(userId, content);
  }

  /// Kirim pesan dengan dukungan `reply_to_id` tanpa mematahkan fake tes lama.
  Future<void> sendWithReply(
    String userId,
    String content, {
    String? replyToId,
  }) async {
    await _client.from(_table).insert({
      'user_id': userId,
      'content': content,
      if (replyToId != null) 'reply_to_id': replyToId,
    });
  }

  @override
  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}

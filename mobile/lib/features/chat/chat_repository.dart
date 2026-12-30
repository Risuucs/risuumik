import 'chat_message.dart';

/// Jumlah pesan terakhir yang ditampilkan.
const kChatLimit = 50;

/// Jeda slow mode chat umum (detik) untuk non-developer.
const kChatSlowModeSeconds = 10;

sealed class ChatEvent {
  const ChatEvent();
}

class ChatInserted extends ChatEvent {
  const ChatInserted(this.id);
  final String id;
}

class ChatDeleted extends ChatEvent {
  const ChatDeleted(this.id);
  final String id;
}

/// Langganan (kembali) tersambung; kejadian yang terlewat tidak diulang.
class ChatResynced extends ChatEvent {
  const ChatResynced();
}

abstract class ChatRepository {
  /// Pesan terakhir, urut lama ke baru.
  Future<List<ChatMessage>> fetchRecent();
  Future<ChatMessage?> fetchById(String id);
  Stream<ChatEvent> events();
  Future<void> send(String userId, String content);
  Future<void> delete(String id);
}

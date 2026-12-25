import 'package:shared_preferences/shared_preferences.dart';

/// Waktu pesan terakhir yang sudah dibaca, disimpan di HP per akun.
abstract class ChatReadStore {
  Future<DateTime?> lastRead(String userId);
  Future<void> setLastRead(String userId, DateTime value);
}

class PrefsChatReadStore implements ChatReadStore {
  final _prefs = SharedPreferencesAsync();

  String _key(String userId) => 'chat_read_$userId';

  @override
  Future<DateTime?> lastRead(String userId) async {
    final raw = await _prefs.getString(_key(userId));
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<void> setLastRead(String userId, DateTime value) =>
      _prefs.setString(_key(userId), value.toUtc().toIso8601String());
}

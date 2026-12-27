import 'package:supabase_flutter/supabase_flutter.dart';

class ReadingStats {
  const ReadingStats({
    required this.chapters,
    required this.comics,
    required this.minutes,
  });

  final int chapters;
  final int comics;
  final int minutes;
}

abstract class ReadingStatsRepository {
  Future<ReadingStats> fetch(String userId);
}

/// Bawaan untuk tes; `main` memakai [SupabaseReadingStatsRepository].
class PlaceholderReadingStatsRepository implements ReadingStatsRepository {
  const PlaceholderReadingStatsRepository();

  @override
  Future<ReadingStats> fetch(String userId) async =>
      const ReadingStats(chapters: 0, comics: 0, minutes: 0);
}

class SupabaseReadingStatsRepository implements ReadingStatsRepository {
  SupabaseReadingStatsRepository(this._client);

  final SupabaseClient _client;

  /// Server selalu memakai akun yang sedang login.
  @override
  Future<ReadingStats> fetch(String userId) async {
    final rows = await _client.rpc<List<dynamic>>('my_reading_stats');
    final row = rows.first as Map<String, dynamic>;
    return ReadingStats(
      chapters: row['chapters'] as int,
      comics: row['comics'] as int,
      minutes: row['minutes'] as int,
    );
  }

  /// Tamu tidak dicatat. Gagal (misalnya offline) tidak mengganggu membaca.
  Future<void> addMinute() async {
    if (_client.auth.currentUser == null) return;
    try {
      await _client.rpc<void>('add_reading_minute');
    } on Object {
      // Menit ini tidak terhitung.
    }
  }
}

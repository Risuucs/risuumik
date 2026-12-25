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

/// Sementara selalu 0. Prompt 4 menggantinya dengan data nyata
/// (migrasi fungsi hitung dan kolom waktu baca).
class PlaceholderReadingStatsRepository implements ReadingStatsRepository {
  const PlaceholderReadingStatsRepository();

  @override
  Future<ReadingStats> fetch(String userId) async =>
      const ReadingStats(chapters: 0, comics: 0, minutes: 0);
}

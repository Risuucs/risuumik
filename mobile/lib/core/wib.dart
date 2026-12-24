/// Tanggal hari ini menurut WIB (UTC+7), sebagai tengah malam UTC.
DateTime todayWib(DateTime now) {
  final wib = now.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(wib.year, wib.month, wib.day);
}

/// Tujuh tanggal Minggu-Sabtu pada minggu berjalan menurut WIB.
List<DateTime> weekOf(DateTime now) {
  final today = todayWib(now);
  final sunday = today.subtract(Duration(days: today.weekday % 7));
  return List.generate(7, (i) => sunday.add(Duration(days: i)));
}

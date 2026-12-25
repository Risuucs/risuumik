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

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Tanggal bergabung menurut WIB, contoh `25 Des 2026`.
String formatJoined(DateTime createdAt) {
  final d = todayWib(createdAt);
  return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
}

/// Jam WIB `14:05`; bila bukan hari ini, `24 Des 14:05`.
String formatChatTime(DateTime createdAt, DateTime now) {
  final wib = createdAt.toUtc().add(const Duration(hours: 7));
  String dua(int v) => v.toString().padLeft(2, '0');
  final jam = '${dua(wib.hour)}:${dua(wib.minute)}';
  if (todayWib(createdAt) == todayWib(now)) return jam;
  return '${wib.day} ${_bulan[wib.month - 1]} $jam';
}

/// Umur akun menurut tanggal WIB: `0 hr`, `N hr` (di bawah 1 bulan), `N bln N hr`.
/// Jangkar bulan dijepit ke akhir bulan (31 Jan + 1 bulan = 28 Feb).
String accountAge(DateTime createdAt, DateTime now) {
  final start = todayWib(createdAt);
  final end = todayWib(now);
  if (end.isBefore(start)) return '0 hr';
  var months = (end.year - start.year) * 12 + end.month - start.month;
  var anchor = _addMonths(start, months);
  if (anchor.isAfter(end)) {
    months--;
    anchor = _addMonths(start, months);
  }
  final days = end.difference(anchor).inDays;
  return months == 0 ? '$days hr' : '$months bln $days hr';
}

DateTime _addMonths(DateTime d, int months) {
  final total = d.year * 12 + d.month - 1 + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final lastDay = DateTime.utc(year, month + 1, 0).day;
  return DateTime.utc(year, month, d.day < lastDay ? d.day : lastDay);
}

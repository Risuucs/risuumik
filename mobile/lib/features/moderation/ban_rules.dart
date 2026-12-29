/// Aturan dan teks moderasi/blokir murni; sama dengan `web/src/lib/ban.ts`.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

/// Pilihan durasi blokir dalam jam; null = permanen.
const List<({String label, int? hours})> kBanDurations = [
  (label: '1 Jam', hours: 1),
  (label: '24 Jam', hours: 24),
  (label: '7 Hari', hours: 168),
  (label: '30 Hari', hours: 720),
  (label: 'Permanen', hours: null),
];

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Format tanggal dan jam WIB: contoh `29 Des 2026 17:30 WIB`.
String formatWibDateTime(DateTime dateTime) {
  final wib = dateTime.toUtc().add(const Duration(hours: 7));
  String dua(int v) => v.toString().padLeft(2, '0');
  return '${wib.day} ${_bulan[wib.month - 1]} ${wib.year} '
      '${dua(wib.hour)}:${dua(wib.minute)} WIB';
}

/// Status blokir akun sendiri.
/// Jika [detailsLoaded] false, detail blokir gagal diambil dari server.
/// Jika [detailsLoaded] true dan [until] null, blokir bersifat permanen.
class BanStatus {
  const BanStatus({
    required this.until,
    required this.reason,
    this.detailsLoaded = true,
  });

  const BanStatus.unknown()
      : until = null,
        reason = null,
        detailsLoaded = false;

  final DateTime? until;
  final String? reason;
  final bool detailsLoaded;

  bool get isPermanent => detailsLoaded && until == null;
}

bool isBanExpired(BanStatus ban, DateTime now) {
  final until = ban.until;
  return ban.detailsLoaded && until != null && !until.isAfter(now);
}

/// Sisa waktu blokir, dibulatkan ke atas per menit: paling banyak dua satuan.
String formatRemainingBan(DateTime? until, DateTime now) {
  if (until == null) return 'Permanen';
  final diffMs = until.difference(now).inMilliseconds;
  final minutes = (diffMs / 60000).ceil();
  if (minutes <= 0) return 'Sudah berakhir';
  if (minutes < 60) return 'Sisa $minutes menit';
  if (minutes < 1440) {
    final hours = minutes ~/ 60;
    final remMinutes = minutes % 60;
    return remMinutes == 0
        ? 'Sisa $hours jam'
        : 'Sisa $hours jam $remMinutes menit';
  }
  final days = minutes ~/ 1440;
  final remHours = (minutes % 1440) ~/ 60;
  return remHours == 0
      ? 'Sisa $days hari'
      : 'Sisa $days hari $remHours jam';
}

String banDurationLabel(int? hours) {
  for (final d in kBanDurations) {
    if (d.hours == hours) return d.label;
  }
  return hours == null ? 'Permanen' : '$hours jam';
}

bool isBannedError(Object error) {
  if (error is PostgrestException) {
    return error.message.contains('akun_diblokir');
  }
  return error.toString().contains('akun_diblokir');
}

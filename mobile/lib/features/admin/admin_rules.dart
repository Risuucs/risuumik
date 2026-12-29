/// Aturan murni Panel Admin & Moderasi.
library;

import '../moderation/ban_rules.dart';

const kAdminMaxExpDelta = 100000;
const kAdminMaxExp = 2000000000;
const kAdminExpPresets = [100, 500, 1000, -100];

bool isValidExpDelta(int? delta) =>
    delta != null && delta != 0 && delta.abs() <= kAdminMaxExpDelta;

int previewExp(int currentExp, int? delta) {
  final added = isValidExpDelta(delta) ? delta! : 0;
  return (currentExp + added).clamp(0, kAdminMaxExp).toInt();
}

bool needsExpConfirm(int delta) => delta <= -1000;

/// Format angka dengan pemisah ribuan titik (id-ID): contoh `1.000`, `-250`.
String formatNumberId(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    if (i > 0 && fromEnd % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return negative ? '-$buffer' : buffer.toString();
}

String moderationActionLabel(String action) => switch (action) {
      'adjust_exp' => 'mengubah EXP',
      'delete_message' => 'menghapus pesan',
      'delete_comment' => 'menghapus komentar',
      'delete_review' => 'menghapus ulasan',
      'ban_user' => 'memblokir',
      'unban_user' => 'membuka blokir',
      _ => action,
    };

String moderationLogDetail(String action, int? amount) {
  if (action == 'adjust_exp' && amount != null) {
    final prefix = amount > 0 ? '+' : '';
    return '$prefix${formatNumberId(amount)} EXP';
  }
  if (action == 'ban_user') {
    return banDurationLabel(amount);
  }
  return '';
}

/// Aturan level dan gelar; sama dengan `web/src/lib/level.ts` dan
/// `0012_exp_gelar.sql`. Tanpa widget.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart' show Color, IconData, Icons;

/// EXP per level akun; sama dengan `private.set_level` di `0013`.
const kExpPerLevel = 100;
const kMaxLevel = 1000;
const kExpChapter = 20;
const kExpComment = 5;
const kExpReview = 1000;

const kDeveloperTitle = 'Developer';

int levelFor(int exp) =>
    math.min(kMaxLevel, math.max(exp, 0) ~/ kExpPerLevel + 1);

typedef LevelProgress = ({
  int level,
  int total,
  bool max,
  int current,
  int remaining,
  double ratio,
});

LevelProgress levelProgress(int exp) {
  final total = math.max(exp, 0);
  final level = levelFor(total);
  final max = level == kMaxLevel;
  final current = max ? kExpPerLevel : total % kExpPerLevel;
  return (
    level: level,
    total: total,
    max: max,
    current: current,
    remaining: kExpPerLevel - current,
    ratio: current / kExpPerLevel,
  );
}

typedef TitleRange = ({String title, int minLevel, int maxLevel, int minExp});

TitleRange _range(String title, int minLevel, int maxLevel) => (
      title: title,
      minLevel: minLevel,
      maxLevel: maxLevel,
      minExp: (minLevel - 1) * kExpPerLevel,
    );

/// Gelar level dari yang terendah. `Developer` di luar daftar ini.
final List<TitleRange> kTitleList = List.unmodifiable([
  _range('Rakyat', 1, 9),
  _range('Knight', 10, 49),
  _range('Baron', 50, 149),
  _range('Viscount', 150, 249),
  _range('Count', 250, 399),
  _range('Marquess', 400, 549),
  _range('Duke', 550, 699),
  _range('Prince', 700, 849),
  _range('King', 850, 999),
  _range('Emperor', 1000, kMaxLevel),
]);

/// Gelar berikutnya beserta sisa level dan EXP; null bila sudah tertinggi.
({String title, int levels, int exp})? nextTitle(int exp) {
  final total = math.max(exp, 0);
  final level = levelFor(total);
  for (final t in kTitleList) {
    if (t.minLevel > level) {
      return (
        title: t.title,
        levels: t.minLevel - level,
        exp: t.minExp - total,
      );
    }
  }
  return null;
}

/// `Developer` berasal dari flag database dan mengalahkan gelar level.
String titleFor(int level, {bool isDeveloper = false}) {
  if (isDeveloper) return kDeveloperTitle;
  for (final t in kTitleList.reversed) {
    if (level >= t.minLevel) return t.title;
  }
  return kTitleList.first.title;
}

/// [background] satu warna, atau dua warna untuk gradasi.
typedef BadgeStyle = ({
  String title,
  IconData icon,
  List<Color> background,
  Color border,
  bool glow,
});

BadgeStyle _badge(
  String title,
  IconData icon,
  List<Color> background,
  Color border, {
  bool glow = false,
}) =>
    (
      title: title,
      icon: icon,
      background: background,
      border: border,
      glow: glow,
    );

final Map<String, BadgeStyle> _badges = {
  for (final b in [
    _badge(kDeveloperTitle, Icons.code, const [Color(0xFF2563EB)],
        const Color(0xFF38BDF8)),
    _badge('Rakyat', Icons.person_outline, const [Color(0xFF334155)],
        const Color(0xFF64748B)),
    _badge('Knight', Icons.shield_outlined, const [Color(0xFF475569)],
        const Color(0xFFCBD5E1)),
    _badge('Baron', Icons.flag_outlined, const [Color(0xFF78350F)],
        const Color(0xFFD97706)),
    _badge('Viscount', Icons.local_florist_outlined, const [Color(0xFF065F46)],
        const Color(0xFF34D399)),
    _badge('Count', Icons.diamond_outlined, const [Color(0xFF115E59)],
        const Color(0xFF2DD4BF)),
    _badge('Marquess', Icons.sports_martial_arts, const [Color(0xFF581C87)],
        const Color(0xFFC084FC)),
    _badge('Duke', Icons.castle_outlined, const [Color(0xFF881337)],
        const Color(0xFFFB7185)),
    _badge('Prince', Icons.auto_awesome_outlined, const [Color(0xFF9A3412)],
        const Color(0xFFFB923C)),
    _badge('King', Icons.workspace_premium_outlined, const [Color(0xFFA16207)],
        const Color(0xFFFACC15), glow: true),
    _badge('Emperor', Icons.military_tech_outlined,
        const [Color(0xFF450A0A), Color(0xFF7F1D1D)], const Color(0xFFFDE047),
        glow: true),
  ])
    b.title: b,
};

/// Data kosong atau level tidak sah jatuh ke `Rakyat`.
BadgeStyle badgeFor(int? level, {bool? isDeveloper}) =>
    _badges[titleFor(level ?? 1, isDeveloper: isDeveloper ?? false)]!;

// Meniru `web/tests/level.test.mts`. Umur akun diuji di `wib_test.dart`.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/level/level.dart';

double _luminance(Color c) {
  double channel(double v) => v <= 0.04045
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

void main() {
  test('level dan gelar di batas tepi', () {
    for (final (exp, level, title) in [
      (0, 1, 'Rakyat'),
      (99, 1, 'Rakyat'),
      (100, 2, 'Rakyat'),
      (899, 9, 'Rakyat'),
      (900, 10, 'Knight'),
      (1000, 11, 'Knight'),
      (4899, 49, 'Knight'),
      (4900, 50, 'Baron'),
      (14899, 149, 'Baron'),
      (14900, 150, 'Viscount'),
      (24899, 249, 'Viscount'),
      (24900, 250, 'Count'),
      (39899, 399, 'Count'),
      (39900, 400, 'Marquess'),
      (54899, 549, 'Marquess'),
      (54900, 550, 'Duke'),
      (69899, 699, 'Duke'),
      (69900, 700, 'Prince'),
      (84899, 849, 'Prince'),
      (84900, 850, 'King'),
      (99899, 999, 'King'),
      (99900, 1000, 'Emperor'),
      (150000, 1000, 'Emperor'),
    ]) {
      expect(levelFor(exp), level, reason: 'level $exp');
      expect(titleFor(levelFor(exp)), title, reason: 'gelar $exp');
    }
  });

  test('Developer tidak bergantung level', () {
    expect(titleFor(1, isDeveloper: true), 'Developer');
    expect(titleFor(1000, isDeveloper: true), 'Developer');
  });

  test('progres bar', () {
    expect(levelProgress(140), (
      level: 2,
      total: 140,
      max: false,
      current: 40,
      remaining: 60,
      ratio: 0.4,
    ));
    final max = levelProgress(150000);
    expect([max.max, max.ratio, max.remaining, max.total],
        [true, 1, 0, 150000]);
    expect(levelProgress(-5).total, 0);
  });

  test('sebelas badge lengkap, unik, dan kontras dengan teks putih', () {
    final badges = [
      for (final level in [1, 10, 50, 150, 250, 400, 550, 700, 850, 1000])
        badgeFor(level),
      badgeFor(1, isDeveloper: true),
    ];
    expect([for (final b in badges) b.title], [
      'Rakyat',
      'Knight',
      'Baron',
      'Viscount',
      'Count',
      'Marquess',
      'Duke',
      'Prince',
      'King',
      'Emperor',
      'Developer',
    ]);
    expect({for (final b in badges) b.icon}.length, 11);
    for (final b in badges) {
      for (final c in b.background) {
        expect(1.05 / (_luminance(c) + 0.05), greaterThanOrEqualTo(4.5),
            reason: b.title);
      }
      expect(b.glow, b.title == 'King' || b.title == 'Emperor',
          reason: b.title);
    }
  });

  test('badge aman saat data kosong', () {
    for (final level in [null, 0, -3]) {
      expect(badgeFor(level).title, 'Rakyat', reason: '$level');
    }
    expect(badgeFor(null, isDeveloper: true).title, 'Developer');
  });

  test('daftar gelar: rentang, EXP minimal, dan 11 gelar', () {
    expect([
      for (final t in kTitleList) (t.title, t.minLevel, t.maxLevel, t.minExp),
    ], [
      ('Rakyat', 1, 9, 0),
      ('Knight', 10, 49, 900),
      ('Baron', 50, 149, 4900),
      ('Viscount', 150, 249, 14900),
      ('Count', 250, 399, 24900),
      ('Marquess', 400, 549, 39900),
      ('Duke', 550, 699, 54900),
      ('Prince', 700, 849, 69900),
      ('King', 850, 999, 84900),
      ('Emperor', 1000, 1000, 99900),
    ]);
    expect(
        {
          for (final t in kTitleList) t.title,
          titleFor(1, isDeveloper: true),
        }.length,
        11);
    for (final t in kTitleList) {
      expect(titleFor(levelFor(t.minExp)), t.title);
    }
  });

  test('gelar berikutnya', () {
    expect(nextTitle(1065), (title: 'Baron', levels: 39, exp: 3835));
    expect(nextTitle(-5), (title: 'Knight', levels: 9, exp: 900));
    expect(nextTitle(99899), (title: 'Emperor', levels: 1, exp: 1));
    expect(nextTitle(99900), isNull);
    expect(nextTitle(150000), isNull);
    expect(nextTitle(0)?.title, 'Knight');
  });
}

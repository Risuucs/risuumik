import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'level.dart';
import 'title_badge.dart';

/// 12345 menjadi `12.345`, seperti `toLocaleString('id-ID')` di web.
String formatNumber(int value) => value
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

/// Daftar gelar dan cara mendapat EXP.
class TitlePanel extends StatelessWidget {
  const TitlePanel({super.key, required this.exp, required this.isDeveloper});

  final int exp;
  final bool isDeveloper;

  @override
  Widget build(BuildContext context) {
    final current = titleFor(levelFor(exp));
    final next = nextTitle(exp);
    return Container(
      key: const Key('daftar-gelar'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardRaised,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Daftar gelar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            next == null
                ? 'Gelar tertinggi sudah tercapai'
                : '${next.levels} level lagi '
                    '(${formatNumber(next.exp)} EXP) ke ${next.title}',
            style: const TextStyle(fontSize: 12, color: AppColors.accent),
          ),
          const SizedBox(height: 8),
          _TitleRow(
            developer: true,
            mark: isDeveloper ? 'Aktif (Override)' : null,
            detail: 'Tim RisuuMik',
            sub: 'Bukan dari EXP',
          ),
          for (final t in kTitleList)
            _TitleRow(
              level: t.minLevel,
              mark: t.title != current
                  ? null
                  : isDeveloper
                      ? 'Peringkat level kamu'
                      : 'Saat ini',
              detail: t.minLevel == t.maxLevel
                  ? 'Lv ${t.minLevel}'
                  : 'Lv ${t.minLevel}–${t.maxLevel}',
              sub: 'mulai ${formatNumber(t.minExp)} EXP',
            ),
          const Divider(height: 24, color: AppColors.border),
          const Text('Cara naik level & dapat EXP',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const _Rule(
              '$kExpPerLevel EXP = naik 1 level',
              'maksimal Level 1.000. EXP tetap bertambah setelahnya.'),
          const _Rule(
              'Baca chapter sampai tamat: +$kExpChapter EXP',
              'sekali per chapter, jeda 60 detik, maks. 50 chapter per hari '
                  '(WIB).'),
          const _Rule(
              'Komentar komik/seri: +$kExpComment EXP',
              'jeda 30 detik, maks. 10 komentar per hari (WIB). Obrolan '
                  'global tidak memberi EXP.'),
          const _Rule('Ulasan/rating web: +1.000 EXP',
              'sekali seumur hidup per akun.'),
          const _Rule(kDeveloperTitle,
              'khusus tim pengembang, menggantikan tampilan gelar level.'),
        ],
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({
    this.level,
    this.developer = false,
    required this.mark,
    required this.detail,
    required this.sub,
  });

  final int? level;
  final bool developer;
  final String? mark;
  final String detail;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final active = mark != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active
            ? AppColors.primary.withValues(alpha: 0.1)
            : AppColors.card,
        borderRadius: BorderRadius.circular(kControlRadius),
        border: Border.all(
            color: active
                ? AppColors.accent.withValues(alpha: 0.5)
                : AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TitleBadge(level: level, isDeveloper: developer),
                if (mark != null)
                  Text(mark!,
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(detail,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
              Text(sub,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.title, this.text);

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$title — ',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.text),
            ),
            TextSpan(text: text),
          ],
        ),
        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'level.dart';

/// Teks dan bilah progres EXP di dalam level.
class ExpBar extends StatelessWidget {
  const ExpBar({super.key, required this.exp});

  final int exp;

  @override
  Widget build(BuildContext context) {
    final progress = levelProgress(exp);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              progress.max
                  ? 'EXP MAX'
                  : 'EXP ${progress.current} / $kExpPerLevel',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              progress.max ? 'MAX' : '${progress.total} total EXP',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: progress.max ? AppColors.accent : AppColors.textDim,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress.ratio,
            minHeight: 10,
            backgroundColor: AppColors.cardRaised,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

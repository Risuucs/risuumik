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
        Text(
            progress.max
                ? 'EXP MAX'
                : 'EXP ${progress.current} / $kExpPerLevel',
            style: const TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.ratio,
            minHeight: 8,
            backgroundColor: AppColors.cardRaised,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../auth/providers.dart';
import '../reading_stats.dart';

class StatsCards extends ConsumerWidget {
  const StatsCards({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // null selama memuat atau gagal: tampil "—", bukan 0.
    final stats = ref.watch(readingStatsProvider(userId)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('STATISTIK',
            style: TextStyle(
                color: AppColors.accent, fontSize: 12, letterSpacing: 1.5)),
        const SizedBox(height: 8),
        StatsRow(stats: stats),
      ],
    );
  }
}

/// Tiga kartu angka; null tampil "—".
class StatsRow extends StatelessWidget {
  const StatsRow({super.key, required this.stats});

  final ReadingStats? stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: _StatCard(
                key: const Key('stat-bab'),
                label: 'Chapter dibaca',
                value: stats?.chapters)),
        const SizedBox(width: 8),
        Expanded(
            child: _StatCard(
                key: const Key('stat-komik'),
                label: 'Komik dibaca',
                value: stats?.comics)),
        const SizedBox(width: 8),
        Expanded(
            child: _StatCard(
                key: const Key('stat-menit'),
                label: 'Menit membaca',
                value: stats?.minutes)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({super.key, required this.label, required this.value});

  final String label;
  final int? value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text('${value ?? '—'}',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

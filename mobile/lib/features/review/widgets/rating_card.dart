import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/ui/skeleton.dart';
import '../../auth/providers.dart';
import '../review_providers.dart';
import '../review_repository.dart';
import 'review_sheet.dart';
import 'star_row.dart';

/// Kartu ringkasan rating di paling bawah Beranda.
class RatingCard extends ConsumerWidget {
  const RatingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(reviewSummaryProvider);
    final mine = ref.watch(myReviewProvider).value;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: summary.when(
          loading: () => const Skeleton(width: double.infinity, height: 160),
          error: (error, _) => Column(
            children: [
              const Text('Gagal memuat rating.'),
              TextButton(
                onPressed: () => ref.invalidate(reviewSummaryProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
          data: (data) => _content(context, ref, data, mine),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    ReviewSummary data,
    MyReview? mine,
  ) {
    final average = data.average;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.cardRaised,
              child: Icon(Icons.star_rounded, color: AppColors.accent),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.cardRaised,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                '${data.count} Ulasan',
                style: const TextStyle(color: AppColors.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${average?.toStringAsFixed(1) ?? '–'} / 5.0',
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: StarRow(
            keyPrefix: 'bintang-kartu',
            value: mine?.rating ?? average?.round() ?? 0,
            onSelected: (n) => _open(context, ref, n),
          ),
        ),
        Text(
          mine == null
              ? 'Ketuk bintang di atas untuk memberi penilaian!'
              : 'Kamu sudah memberi ${mine.rating}/5 — ketuk untuk edit',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _open(context, ref, null),
          child: Text(mine == null ? 'Beri Ulasan' : 'Edit Ulasan'),
        ),
      ],
    );
  }

  /// [rating] null = tombol; pakai rating sendiri bila ada.
  Future<void> _open(BuildContext context, WidgetRef ref, int? rating) async {
    if (ref.read(userIdProvider).value == null) {
      await _askLogin(context);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    // Tunggu ulasan lama supaya tidak tertimpa form kosong.
    final MyReview? mine;
    try {
      mine = await ref.read(myReviewProvider.future);
    } on Object {
      ref.invalidate(myReviewProvider);
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal memuat ulasanmu. Coba lagi.')),
      );
      return;
    }
    if (!context.mounted) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (sheet) => ReviewSheet(
        rating: rating ?? mine?.rating ?? 0,
        existing: mine,
      ),
    );
    if (saved != true || !context.mounted) return;
    ref.invalidate(myReviewProvider);
    ref.invalidate(reviewSummaryProvider);
    messenger.showSnackBar(
      const SnackBar(content: Text('Ulasan tersimpan. Terima kasih!')),
    );
  }

  Future<void> _askLogin(BuildContext context) async {
    final path = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Butuh akun'),
        content: const Text(
          'Rating terverifikasi butuh akun. Masuk atau daftar dulu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, '/daftar'),
            child: const Text('Daftar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, '/masuk'),
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
    if (path != null && context.mounted) await context.push(path);
  }
}

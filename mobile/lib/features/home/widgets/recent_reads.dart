import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../sources/ui/cover_image.dart';
import '../../comic/comic_repository.dart';
import '../../comic/providers.dart';
import '../../comic/reader_screen.dart';

const _maxItems = 10;

/// Bacaan terakhir. Disembunyikan untuk tamu, saat kosong, atau gagal dimuat
/// (tab Riwayat yang menampilkan pesan gagal).
class RecentReads extends ConsumerWidget {
  const RecentReads({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    final items = history.hasError ? null : history.value;
    if (items == null || items.isEmpty) return const SizedBox.shrink();
    final shown = items.take(_maxItems).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Terakhir Dibaca',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/riwayat'),
                child: const Text('Lihat Lainnya'),
              ),
            ],
          ),
          SizedBox(
            height: 220,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: shown.length,
              separatorBuilder: (context, i) => const SizedBox(width: 12),
              itemBuilder: (context, i) => _card(context, shown[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, HistoryEntry item) {
    final cover = item.cover;
    final progress = item.totalPages > 0
        ? ((item.page + 1) / item.totalPages).clamp(0.0, 1.0)
        : 0.0;
    return SizedBox(
      width: 110,
      child: InkWell(
        onTap: () => context.push(
          readerPath(item.sourceId, item.slug, item.chapterSlug),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 150,
                child: cover == null || !cover.hasScheme
                    ? const ColoredBox(
                        color: AppColors.card,
                        child: Icon(Icons.menu_book_rounded),
                      )
                    : CoverImage(sourceId: item.sourceId, url: cover),
              ),
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: progress, minHeight: 3),
            const SizedBox(height: 4),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              item.chapterTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

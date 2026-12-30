import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/empty_state.dart';
import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../sources/ui/cover_image.dart';
import '../comic/providers.dart';
import '../comic/reader_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: const HistoryListBody(),
    );
  }
}

/// Isi daftar riwayat baca; dipakai oleh tab Riwayat di Pustaka dan `/riwayat`.
class HistoryListBody extends ConsumerWidget {
  const HistoryListBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: _body(context, ref),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    if (history.hasError) {
      return Center(
        key: const ValueKey('history-error'),
        child: TextButton(
          onPressed: () => ref.invalidate(historyProvider),
          child: const Text('Gagal memuat riwayat. Coba lagi'),
        ),
      );
    }
    final items = history.value;
    if (items == null) {
      return const SkeletonList(key: ValueKey('history-skeleton'));
    }
    if (items.isEmpty) {
      return const EmptyState(
        key: ValueKey('history-empty'),
        icon: Icons.history_rounded,
        message: 'Belum ada riwayat',
      );
    }
    return ListView.separated(
      key: const ValueKey('history-list'),
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final item = items[i];
        final cover = item.cover;
        final chapterLabel = item.chapterTitle.replaceFirst(
          RegExp(r'^Chapter\s+', caseSensitive: false),
          'Ch. ',
        );
        final pageLabel = item.totalPages > 0
            ? 'Hal ${item.page + 1}/${item.totalPages}'
            : 'Hal ${item.page + 1}';
        final progress = item.totalPages > 0
            ? ((item.page + 1) / item.totalPages).clamp(0.0, 1.0).toDouble()
            : 0.0;
        final percent = (progress * 100).round();

        return Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push(
              readerPath(item.sourceId, item.slug, item.chapterSlug),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 48,
                      height: 68,
                      child: cover == null || !cover.hasScheme
                          ? const ColoredBox(
                              color: AppColors.cardRaised,
                              child: Icon(Icons.menu_book_rounded,
                                  color: AppColors.textMuted),
                            )
                          : CoverImage(sourceId: item.sourceId, url: cover),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$chapterLabel · $pageLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        if (item.totalPages > 0) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 4,
                              backgroundColor: AppColors.cardRaised,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (item.totalPages > 0)
                        Text(
                          '$percent%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                      const SizedBox(height: 4),
                      const Icon(Icons.chevron_right_rounded,
                          size: 18, color: AppColors.textDim),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

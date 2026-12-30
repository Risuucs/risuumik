import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/empty_state.dart';
import '../../core/theme.dart';
import '../../core/ui/skeleton.dart';
import '../../sources/ui/cover_image.dart';
import '../auth/providers.dart';
import '../comic/comic_repository.dart';
import '../comic/downloads.dart';
import '../comic/providers.dart';
import '../comic/reader_screen.dart';
import '../history/history_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pustaka'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Favorit'),
              Tab(text: 'Riwayat'),
              Tab(text: 'Diunduh'),
              Tab(text: 'Status Baca'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _Favorites(),
            HistoryListBody(),
            _Downloads(),
            _Favorites(byStatus: true),
          ],
        ),
      ),
    );
  }
}

const _statuses = {
  'reading': 'Dibaca',
  'completed': 'Selesai',
  'plan': 'Rencana',
};

/// Tab Favorit, atau Status Baca bila [byStatus].
class _Favorites extends ConsumerWidget {
  const _Favorites({this.byStatus = false});

  final bool byStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    if (favorites.hasError) {
      return Center(
        child: TextButton(
          onPressed: () => ref.invalidate(favoritesProvider),
          child: const Text('Gagal memuat. Coba lagi'),
        ),
      );
    }
    final items = favorites.value;
    if (items == null) {
      return const AnimatedSwitcher(
        duration: Duration(milliseconds: 220),
        child: SkeletonList(key: ValueKey('lib-skeleton')),
      );
    }
    if (items.isEmpty) {
      return EmptyState(
        icon: byStatus
            ? Icons.bookmarks_outlined
            : Icons.favorite_border_rounded,
        message: byStatus
            ? 'Belum ada status baca.\nTambahkan komik ke favorit dulu.'
            : 'Belum ada favorit',
      );
    }
    if (!byStatus) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _tile(context, ref, items[i]),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final status in _statuses.entries)
          if (items.any((i) => i.category == status.key)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
              child: Text(
                status.value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            for (final item in items)
              if (item.category == status.key)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _tile(context, ref, item),
                ),
            const SizedBox(height: 4),
          ],
      ],
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, FavoriteComic item) {
    final cover = item.cover;
    final statusLabel = _statuses[item.category] ?? item.category;
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(
          '/komik/${item.sourceId}/${Uri.encodeComponent(item.slug)}',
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
                      statusLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (byStatus)
                PopupMenuButton<String>(
                  tooltip: 'Ubah status',
                  initialValue: item.category,
                  onSelected: (category) =>
                      _setStatus(context, ref, item, category),
                  itemBuilder: (context) => [
                    for (final status in _statuses.entries)
                      PopupMenuItem(
                        value: status.key,
                        child: Text(status.value),
                      ),
                  ],
                )
              else
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textDim),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref,
    FavoriteComic item,
    String category,
  ) async {
    final userId = ref.read(userIdProvider).value;
    if (userId == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(comicRepositoryProvider)
          .setCategory(userId, item.sourceId, item.slug, category);
      ref.invalidate(favoritesProvider);
    } on Object {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal mengubah status')),
      );
    }
  }
}

class _Downloads extends ConsumerWidget {
  const _Downloads();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = [...?ref.watch(downloadListProvider).value]..sort((a, b) {
        final title = a.comicTitle.compareTo(b.comicTitle);
        return title != 0 ? title : (a.number ?? 0).compareTo(b.number ?? 0);
      });
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.download_rounded,
        message: 'Belum ada unduhan',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final item = items[i];
        return Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            title: Text(
              item.comicTitle,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              item.chapterTitle,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            onTap: () => context.push(
              readerPath(item.sourceId, item.comicSlug, item.chapterSlug),
            ),
            trailing: IconButton(
              tooltip: 'Hapus unduhan',
              icon: const Icon(Icons.delete_outline,
                  color: AppColors.textMuted),
              onPressed: () =>
                  ref.read(downloadQueueProvider.notifier).remove(item),
            ),
          ),
        );
      },
    );
  }
}

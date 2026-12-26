import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_version.dart';
import '../../core/empty_state.dart';
import '../../sources/ui/source_image.dart';
import '../auth/providers.dart';
import '../comic/comic_repository.dart';
import '../comic/downloads.dart';
import '../comic/providers.dart';
import '../comic/reader_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Koleksi'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Favorit'),
              Tab(text: 'Diunduh'),
              Tab(text: 'Status Baca'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _Favorites(),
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
      return const Center(child: CircularProgressIndicator());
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
      return ListView(
        children: [for (final item in items) _tile(context, ref, item)],
      );
    }
    return ListView(
      children: [
        for (final status in _statuses.entries)
          if (items.any((i) => i.category == status.key)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                status.value,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final item in items)
              if (item.category == status.key) _tile(context, ref, item),
          ],
      ],
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, FavoriteComic item) {
    final cover = item.cover;
    return ListTile(
      leading: SizedBox(
        width: 40,
        height: 56,
        child: cover == null || !cover.hasScheme
            ? const Icon(Icons.menu_book_rounded)
            : SourceImage(
                url: cover,
                headers: const {'User-Agent': 'RisuuMik/$kAppVersion'},
              ),
      ),
      title: Text(item.title),
      trailing: byStatus
          ? PopupMenuButton<String>(
              tooltip: 'Ubah status',
              initialValue: item.category,
              onSelected: (category) => _setStatus(context, ref, item, category),
              itemBuilder: (context) => [
                for (final status in _statuses.entries)
                  PopupMenuItem(value: status.key, child: Text(status.value)),
              ],
            )
          : null,
      onTap: () => context.push(
        '/komik/${item.sourceId}/${Uri.encodeComponent(item.slug)}',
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
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        return ListTile(
          title: Text(item.comicTitle),
          subtitle: Text(item.chapterTitle),
          onTap: () => context.push(
            readerPath(item.sourceId, item.comicSlug, item.chapterSlug),
          ),
          trailing: IconButton(
            tooltip: 'Hapus unduhan',
            icon: const Icon(Icons.delete_outline),
            onPressed: () =>
                ref.read(downloadQueueProvider.notifier).remove(item),
          ),
        );
      },
    );
  }
}

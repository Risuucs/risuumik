import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_version.dart';
import '../../core/empty_state.dart';
import '../../sources/ui/source_image.dart';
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
            EmptyState(
              icon: Icons.bookmarks_outlined,
              message: 'Belum ada status baca',
            ),
          ],
        ),
      ),
    );
  }
}

class _Favorites extends ConsumerWidget {
  const _Favorites();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    if (favorites.hasError) {
      return Center(
        child: TextButton(
          onPressed: () => ref.invalidate(favoritesProvider),
          child: const Text('Gagal memuat favorit. Coba lagi'),
        ),
      );
    }
    final items = favorites.value;
    if (items == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.favorite_border_rounded,
        message: 'Belum ada favorit',
      );
    }
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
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
          onTap: () => context.push(
            '/komik/${item.sourceId}/${Uri.encodeComponent(item.slug)}',
          ),
        );
      },
    );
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

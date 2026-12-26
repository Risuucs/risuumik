import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_version.dart';
import '../../core/empty_state.dart';
import '../../sources/ui/source_image.dart';
import '../comic/providers.dart';
import '../comic/reader_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: _body(context, ref),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    if (history.hasError) {
      return Center(
        child: TextButton(
          onPressed: () => ref.invalidate(historyProvider),
          child: const Text('Gagal memuat riwayat. Coba lagi'),
        ),
      );
    }
    final items = history.value;
    if (items == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.history_rounded,
        message: 'Belum ada riwayat',
      );
    }
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        final cover = item.cover;
        final page = item.totalPages > 0
            ? 'Halaman ${item.page + 1} dari ${item.totalPages}'
            : 'Halaman ${item.page + 1}';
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
          title: Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text('${item.chapterTitle}\n$page'),
          isThreeLine: true,
          onTap: () => context.push(
            readerPath(item.sourceId, item.slug, item.chapterSlug),
          ),
        );
      },
    );
  }
}

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/models.dart';
import '../../sources/providers.dart';
import 'download_store.dart';

/// Di-override di `main`.
final downloadStoreProvider =
    Provider<DownloadStore>((ref) => const EmptyDownloadStore());

final downloadListProvider = FutureProvider<List<DownloadInfo>>(
  (ref) => ref.watch(downloadStoreProvider).list(),
);

/// Antrean unduhan: kunci chapter ke progres 0-1, atau -1 bila gagal.
class DownloadQueue extends Notifier<Map<String, double>> {
  Future<void> _tail = Future.value();

  @override
  Map<String, double> build() => const {};

  /// Satu per satu supaya sumber tidak dibanjiri.
  void add(DownloadInfo info) {
    final current = state[info.key];
    if (current != null && current >= 0) return;
    state = {...state, info.key: 0};
    _tail = _tail.then((_) => _download(info));
  }

  Future<void> _download(DownloadInfo info) async {
    try {
      final adapter = ref
          .read(allAdaptersProvider)
          .firstWhere((a) => a.id == info.sourceId);
      final pages = await adapter.getChapterPages(info.chapterSlug);
      await ref
          .read(downloadStoreProvider)
          .save(info, _bytes(info.key, pages));
      state = {...state}..remove(info.key);
      ref.invalidate(downloadListProvider);
    } on Object {
      state = {...state, info.key: -1};
    }
  }

  Stream<Uint8List> _bytes(String key, List<ComicPage> pages) async* {
    final http = ref.read(sourceHttpProvider);
    for (var i = 0; i < pages.length; i++) {
      final response =
          await http.get(pages[i].url, headers: pages[i].headers);
      yield Uint8List.fromList(response.bytes);
      state = {...state, key: (i + 1) / pages.length};
    }
  }

  Future<void> remove(DownloadInfo info) async {
    await ref.read(downloadStoreProvider).delete(info);
    ref.invalidate(downloadListProvider);
  }
}

final downloadQueueProvider =
    NotifierProvider<DownloadQueue, Map<String, double>>(DownloadQueue.new);

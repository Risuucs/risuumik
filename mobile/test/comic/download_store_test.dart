import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/comic/download_store.dart';

const _info = DownloadInfo(
  sourceId: 'x',
  sourceName: 'Sumber',
  comicSlug: 'komik',
  comicTitle: 'Judul',
  chapterSlug: 'bab/1',
  chapterTitle: 'Chapter 1',
  number: 1,
);

void main() {
  late Directory temp;
  late FileDownloadStore store;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('unduhan');
    store = FileDownloadStore(() async => temp);
  });
  tearDown(() => temp.delete(recursive: true));

  test('simpan, baca, hapus', () async {
    await store.save(
      _info,
      Stream.fromIterable([
        Uint8List.fromList([1]),
        Uint8List.fromList([2]),
      ]),
    );
    expect((await store.list()).single.chapterSlug, 'bab/1');
    expect(await store.pages('x', 'bab/1'), hasLength(2));

    await store.delete(_info);
    expect(await store.list(), isEmpty);
    expect(await store.pages('x', 'bab/1'), isNull);
  });

  test('unduhan gagal tidak menyisakan data', () async {
    await expectLater(
      store.save(_info, Stream.error(Exception('putus'))),
      throwsException,
    );
    expect(await store.list(), isEmpty);
  });
}

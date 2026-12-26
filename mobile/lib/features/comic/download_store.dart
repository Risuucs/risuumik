import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../sources/models.dart';

/// Keterangan satu chapter yang tersimpan di HP.
class DownloadInfo {
  const DownloadInfo({
    required this.sourceId,
    required this.sourceName,
    required this.comicSlug,
    required this.comicTitle,
    required this.chapterSlug,
    required this.chapterTitle,
    this.number,
    this.type,
  });

  factory DownloadInfo.fromMap(Map<String, dynamic> map) => DownloadInfo(
        sourceId: map['sourceId'] as String,
        sourceName: map['sourceName'] as String,
        comicSlug: map['comicSlug'] as String,
        comicTitle: map['comicTitle'] as String,
        chapterSlug: map['chapterSlug'] as String,
        chapterTitle: map['chapterTitle'] as String,
        number: (map['number'] as num?)?.toDouble(),
        type: map['type'] as String?,
      );

  final String sourceId;
  final String sourceName;
  final String comicSlug;
  final String comicTitle;
  final String chapterSlug;
  final String chapterTitle;
  final double? number;
  final String? type;

  String get key => downloadKey(sourceId, chapterSlug);

  Map<String, Object?> toMap() => {
        'sourceId': sourceId,
        'sourceName': sourceName,
        'comicSlug': comicSlug,
        'comicTitle': comicTitle,
        'chapterSlug': chapterSlug,
        'chapterTitle': chapterTitle,
        'number': number,
        'type': type,
      };
}

/// Nama folder pendek dan aman (hash FNV-1a dua arah).
String downloadKey(String sourceId, String chapterSlug) {
  final bytes = utf8.encode('$sourceId|$chapterSlug');
  String hash(Iterable<int> input) {
    var value = 0x811c9dc5;
    for (final byte in input) {
      value = ((value ^ byte) * 0x01000193) & 0xffffffff;
    }
    return value.toRadixString(16).padLeft(8, '0');
  }

  return '${hash(bytes)}${hash(bytes.reversed)}';
}

abstract class DownloadStore {
  Future<List<DownloadInfo>> list();

  /// Null bila chapter belum diunduh.
  Future<List<ComicPage>?> pages(String sourceId, String chapterSlug);
  Future<void> save(DownloadInfo info, Stream<Uint8List> pages);
  Future<void> delete(DownloadInfo info);
}

/// Bawaan untuk tes: tidak menyimpan apa pun.
class EmptyDownloadStore implements DownloadStore {
  const EmptyDownloadStore();

  @override
  Future<List<DownloadInfo>> list() async => const [];

  @override
  Future<List<ComicPage>?> pages(String sourceId, String chapterSlug) async =>
      null;

  @override
  Future<void> save(DownloadInfo info, Stream<Uint8List> pages) async {}

  @override
  Future<void> delete(DownloadInfo info) async {}
}

/// Satu folder per chapter. `meta.json` ditulis terakhir sebagai tanda utuh.
class FileDownloadStore implements DownloadStore {
  FileDownloadStore(this._base);

  final Future<Directory> Function() _base;

  Future<Directory> _root() async =>
      Directory('${(await _base()).path}/unduhan');

  Future<Directory> _folder(String key) async =>
      Directory('${(await _root()).path}/$key');

  @override
  Future<List<DownloadInfo>> list() async {
    final root = await _root();
    if (!await root.exists()) return const [];
    final result = <DownloadInfo>[];
    await for (final entry in root.list()) {
      try {
        final text = await File('${entry.path}/meta.json').readAsString();
        result.add(
          DownloadInfo.fromMap(jsonDecode(text) as Map<String, dynamic>),
        );
      } on Object {
        // Unduhan setengah jadi atau rusak dilewati.
      }
    }
    return result;
  }

  @override
  Future<List<ComicPage>?> pages(String sourceId, String chapterSlug) async {
    final folder = await _folder(downloadKey(sourceId, chapterSlug));
    if (!await File('${folder.path}/meta.json').exists()) return null;
    final pages = <ComicPage>[];
    var file = File('${folder.path}/0');
    while (await file.exists()) {
      pages.add(ComicPage(index: pages.length, url: file.uri));
      file = File('${folder.path}/${pages.length}');
    }
    return pages.isEmpty ? null : pages;
  }

  @override
  Future<void> save(DownloadInfo info, Stream<Uint8List> pages) async {
    final folder = await _folder(info.key);
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    try {
      var index = 0;
      await for (final bytes in pages) {
        await File('${folder.path}/${index++}').writeAsBytes(bytes);
      }
      await File('${folder.path}/meta.json')
          .writeAsString(jsonEncode(info.toMap()));
    } on Object {
      await folder.delete(recursive: true);
      rethrow;
    }
  }

  @override
  Future<void> delete(DownloadInfo info) async {
    final folder = await _folder(info.key);
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}

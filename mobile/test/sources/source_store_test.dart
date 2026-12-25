import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/config/source_config.dart';
import 'package:risuumik/sources/config/source_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

SourceConfig _cfg(String id, {int version = 1}) => SourceConfig.parse(jsonEncode({
      'schema': 1,
      'id': id,
      'name': 'Sumber $id',
      'language': 'id',
      'version': version,
      'mirrors': ['https://komik.example'],
      'latest': {
        'path': '/terbaru?page={page}',
        'item': '.kartu',
        'title': {'selector': '.judul'},
        'slug': {'selector': 'a', 'attr': 'href'},
      },
    }));

void main() {
  test('FileSourceStore simpan, muat, hapus, lewati berkas rusak, tolak mangadex',
      () async {
    SharedPreferences.setMockInitialValues({});
    final temp = await Directory.systemTemp.createTemp('risuumik_store_');
    addTearDown(() => temp.delete(recursive: true));

    final store = FileSourceStore(baseDir: () async => temp);
    final c = _cfg('contoh');

    await store.save(c);
    final sourcesDir = Directory('${temp.path}${Platform.pathSeparator}sources');
    await File('${sourcesDir.path}${Platform.pathSeparator}rusak.json')
        .writeAsString('{bukan json');

    final loaded = await store.load();
    expect(loaded.map((e) => e.id), ['contoh']);

    await expectLater(
      store.save(_cfg('mangadex')),
      throwsA(isA<ConfigError>()),
    );

    await store.remove('contoh');
    expect(await store.load(), isEmpty);
  });
}

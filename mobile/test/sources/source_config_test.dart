import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/config/source_config.dart';
import 'package:risuumik/sources/models.dart';

Map<String, dynamic> _valid() => {
      'schema': 1,
      'id': 'contoh',
      'name': 'Sumber Contoh',
      'language': 'id',
      'version': 1,
      'mirrors': ['https://komik.example'],
      'latest': {
        'path': '/terbaru?page={page}',
        'item': '.kartu',
        'title': {'selector': '.judul'},
        'slug': {'selector': 'a', 'attr': 'href'},
        'cover': {'selector': 'img', 'attr': 'src'},
      },
    };

SourceConfig _parse(void Function(Map<String, dynamic>) change) {
  final map = _valid();
  change(map);
  return SourceConfig.parse(jsonEncode(map));
}

Matcher get _ditolak => throwsA(isA<ConfigError>());

void main() {
  test('contoh di docs lolos parse', () {
    final json = File('../docs/sources-example.json').readAsStringSync();
    final config = SourceConfig.parse(json);
    expect(config.id, 'contoh');
    expect(config.mirrors.length, 2);
    expect(config.pages!.attrs, ['data-src', 'src']);
  });

  test('bagian yang tidak diisi bernilai null', () {
    final config = _parse((m) {});
    expect(config.latest, isNotNull);
    expect(config.popular, isNull);
    expect(config.pages, isNull);
  });

  test('toJson bisa diparse lagi', () {
    final config = _parse((m) {});
    expect(SourceConfig.parse(config.toJson()).id, 'contoh');
  });

  test('garis miring di akhir mirror dibuang', () {
    final config = _parse((m) => m['mirrors'] = ['https://komik.example/']);
    expect(config.mirrors.single.toString(), 'https://komik.example');
  });

  test('schema, id, dan version', () {
    expect(() => _parse((m) => m['schema'] = 2), _ditolak);
    expect(() => _parse((m) => m['id'] = 'AB'), _ditolak);
    expect(() => _parse((m) => m['version'] = '1'), _ditolak);
  });

  test('mirror terlarang', () {
    for (final url in [
      'http://komik.example',
      'https://127.0.0.1',
      'https://[::1]',
      'https://2130706433',
      'https://localhost',
      'https://localhost.',
      'https://x.local',
      'https://x.internal',
      'https://u@x.example',
      'https://x.example/path',
      'https://x.example?a=1',
    ]) {
      expect(() => _parse((m) => m['mirrors'] = [url]), _ditolak, reason: url);
    }
  });

  test('jumlah mirror 1 sampai 5', () {
    expect(() => _parse((m) => m['mirrors'] = <String>[]), _ditolak);
    expect(
        () => _parse((m) => m['mirrors'] =
            List.generate(6, (i) => 'https://m$i.example')),
        _ditolak);
  });

  test('header hanya Referer dan Accept-Language', () {
    expect(
        _parse((m) => m['headers'] = {'Referer': '{mirror}/'}).headers,
        {'Referer': '{mirror}/'});
    expect(() => _parse((m) => m['headers'] = {'Cookie': 'a=b'}), _ditolak);
    expect(() => _parse((m) => m['headers'] = {'Referer': 'a\r\nb'}),
        _ditolak);
  });

  test('batas selektor dan regex', () {
    Map<String, dynamic> title(Map<String, dynamic> m) =>
        (m['latest'] as Map<String, dynamic>)['title'] as Map<String, dynamic>;
    expect(() => _parse((m) => title(m)['selector'] = 'a' * 201), _ditolak);
    expect(() => _parse((m) => title(m)['regex'] = 'a' * 201), _ditolak);
    expect(() => _parse((m) => title(m)['regex'] = '(['), _ditolak);
  });

  test('path harus relatif dan memuat penanda wajib', () {
    Map<String, dynamic> latest(Map<String, dynamic> m) =>
        m['latest'] as Map<String, dynamic>;
    expect(
        () => _parse((m) => latest(m)['path'] = '//lain.example'), _ditolak);
    expect(() => _parse((m) => latest(m)['path'] = 'terbaru'), _ditolak);
    expect(() => _parse((m) => m['search'] = {...latest(m), 'path': '/cari'}),
        _ditolak);
  });

  test('ukuran dan bentuk berkas', () {
    expect(() => SourceConfig.parse('[]'), _ditolak);
    expect(() => SourceConfig.parse('bukan json'), _ditolak);
    expect(() => SourceConfig.parse(' ' * 65537), _ditolak);
  });

  test('urutan chapter: nomor turun, tanpa nomor di akhir', () {
    ComicChapter c(String slug, double? number, [DateTime? date]) =>
        ComicChapter(slug: slug, title: slug, number: number, date: date);
    final list = [
      c('extra', null),
      c('2', 2),
      c('10', 10),
      c('10.5', 10.5),
      c('baru', null, DateTime.utc(2026)),
    ]..sort(compareChapters);
    expect([for (final x in list) x.slug],
        ['10.5', '10', '2', 'baru', 'extra']);
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/adapters/configurable_html_adapter.dart';
import 'package:risuumik/sources/adapters/value_picker.dart';
import 'package:risuumik/sources/config/source_config.dart';
import 'package:risuumik/sources/net/source_http.dart';
import 'package:risuumik/sources/source_error.dart';

import 'fake_source_http.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

SourceResponse _html(Uri url, String body, {int status = 200}) {
  return SourceResponse(
    status: status,
    headers: const {
      'content-type': ['text/html; charset=utf-8']
    },
    bytes: Uint8List.fromList(utf8.encode(body)),
    url: url,
  );
}

Future<String?> _syncRegex(String pattern, String input) async {
  final match = RegExp(pattern).firstMatch(input);
  if (match == null) return null;
  return match.groupCount >= 1 ? match.group(1) : match.group(0);
}

SourceConfig _sampleConfig({bool withPopular = true, String? chapterPath}) {
  final json = {
    'schema': 1,
    'id': 'contoh',
    'name': 'Sumber Contoh',
    'language': 'id',
    'version': 1,
    'mirrors': ['https://komik.example', 'https://cadangan.example'],
    'headers': {'Referer': '{mirror}/'},
    'latest': {
      'path': '/terbaru?page={page}',
      'item': '.kartu',
      'title': {'selector': '.judul'},
      'slug': {'selector': 'a', 'attr': 'href', 'regex': r'/komik/(.+?)/?$'},
      'cover': {'selector': 'img', 'attr': 'data-src', 'attrFallback': 'src'},
      'latestChapter': {'selector': '.bab'},
      'hasNext': 'a.berikutnya',
    },
    if (withPopular)
      'popular': {
        'path': '/populer?page={page}',
        'item': '.kartu',
        'title': {'selector': '.judul'},
        'slug': {'selector': 'a', 'attr': 'href', 'regex': r'/komik/(.+?)/?$'},
      },
    'search': {
      'path': '/cari?q={query}&page={page}',
      'item': '.kartu',
      'title': {'selector': '.judul'},
      'slug': {'selector': 'a', 'attr': 'href', 'regex': r'/komik/(.+?)/?$'},
    },
    'detail': {
      'path': '/komik/{slug}',
      'title': {'selector': 'h1'},
      'cover': {'selector': '.sampul img', 'attr': 'src'},
      'description': {'selector': '.sinopsis'},
      'status': {'selector': '.status'},
      'genres': {'selector': '.genre a'},
    },
    'chapters': {
      'path': chapterPath ?? '/komik/{slug}',
      'item': '.daftar-bab li',
      'slug': {'selector': 'a', 'attr': 'href', 'regex': r'/baca/(.+?)/?$'},
      'title': {'selector': 'a'},
      'number': {'selector': 'a', 'regex': r'(\d+(?:[.,]\d+)?)'},
      'date': {'selector': 'time', 'attr': 'datetime'},
      'hasNext': 'a.berikutnya',
    },
    'pages': {
      'path': '/baca/{slug}',
      'item': '#pembaca img',
      'attrs': ['data-src', 'src'],
    },
  };
  return SourceConfig.parse(jsonEncode(json));
}

void main() {
  test('daftar terbaru, attrFallback, lewati kartu tanpa judul, dan hasNext',
      () async {
    final http = FakeSourceHttp((url, _) => _html(url, _fixture('list.html')));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );

    final list = await adapter.getLatestUpdates(page: 2);
    expect(http.requests.single.url.toString(),
        'https://komik.example/terbaru?page=2');
    expect(list.hasNext, isTrue);
    expect(list.items.map((e) => e.slug), ['pahlawan-satu', 'raja-hutan']);
    expect(list.items.first.cover.toString(),
        'https://cdn.komik.example/cover1.jpg');
    expect(list.items.first.latestChapter, 'Ch. 12');
    expect(list.items.last.cover.toString(), 'https://komik.example/cover3.jpg');
  });

  test('query pencarian di-encode dengan benar', () async {
    final http = FakeSourceHttp((url, _) => _html(url, _fixture('list.html')));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );
    await adapter.searchComics('raja & hutan');
    expect(http.requests.single.url.queryParameters['q'], 'raja & hutan');
  });

  test('halaman besar tanpa satu pun kartu cocok melempar ParseError', () async {
    final bigEmpty = '<html><body>${'x' * 600}</body></html>';
    final http = FakeSourceHttp((url, _) => _html(url, bigEmpty));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );
    expect(
      () => adapter.getLatestUpdates(),
      throwsA(isA<ParseError>()),
    );
  });

  test('detail komik dan genre terbaca', () async {
    final http = FakeSourceHttp((url, _) => _html(url, _fixture('detail.html')));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );
    final detail = await adapter.getComicDetail('pahlawan-satu');
    expect(detail.title, 'Pahlawan Satu');
    expect(detail.cover.toString(), 'https://komik.example/covers/pahlawan.jpg');
    expect(detail.status, 'Ongoing');
    expect(detail.genres, ['Aksi', 'Fantasi']);
  });

  test('chapter 10,5 menjadi 10.5 dan tanpa nomor berada di akhir', () async {
    final http =
        FakeSourceHttp((url, _) => _html(url, _fixture('chapters.html')));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );
    final chapters = await adapter.getChapters('pahlawan-satu');
    expect(chapters.map((c) => c.slug), [
      'a/chapter-10-5',
      'a/chapter-10',
      'a/oneshot',
    ]);
    expect(chapters.first.number, 10.5);
    expect(chapters.last.number, isNull);
  });

  test('halaman gambar memakai data-src lalu src dan header Referer mirror',
      () async {
    final http = FakeSourceHttp((url, _) => _html(url, _fixture('pages.html')));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );
    final pages = await adapter.getChapterPages('a/chapter-10');
    expect(pages.length, 2);
    expect(pages.first.url.toString(), 'https://komik.example/img/1.jpg');
    expect(pages.last.url.toString(), 'https://cdn.komik.example/img/2.jpg');
    expect(pages.first.headers['Referer'], 'https://komik.example/');
  });

  test('normalizeSlug menerima path wajar dan menolak traversal/skema', () {
    expect(normalizeSlug('/a/chapter-1/'), 'a/chapter-1');
    expect(normalizeSlug('../rahasia'), isNull);
    expect(normalizeSlug('//evil.example/x'), isNull);
    expect(normalizeSlug('javascript:alert(1)'), isNull);
    expect(normalizeSlug(''), isNull);
  });

  test('mirror 1 gagal 503 pindah ke mirror 2 dan diingat', () async {
    final http = FakeSourceHttp((url, _) {
      if (url.host == 'komik.example') {
        throw const NetworkError('Server error', 503);
      }
      return _html(url, _fixture('list.html'));
    });
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );

    await adapter.getLatestUpdates();
    expect(adapter.baseUrl.host, 'cadangan.example');
    http.requests.clear();

    await adapter.getLatestUpdates();
    expect(http.requests.single.url.host, 'cadangan.example');
  });

  test('ChallengeError tidak mencoba mirror kedua', () async {
    final http = FakeSourceHttp((url, _) => throw ChallengeError(url));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(),
      http,
      regexRunner: _syncRegex,
    );

    await expectLater(
      adapter.getLatestUpdates(),
      throwsA(isA<ChallengeError>()),
    );
    expect(http.requests.length, 1);
  });

  test('bagian config yang tidak ada melempar UnsupportedSourceError', () {
    final http = FakeSourceHttp((url, _) => _html(url, _fixture('list.html')));
    final adapter = ConfigurableHtmlAdapter(
      _sampleConfig(withPopular: false),
      http,
      regexRunner: _syncRegex,
    );
    expect(
      () => adapter.getPopular(),
      throwsA(isA<UnsupportedSourceError>()),
    );
  });

  test('selektor tidak sah atau tidak didukung ditolak saat parse config', () {
    final bad = jsonEncode({
      'schema': 1,
      'id': 'contoh',
      'name': 'Sumber Contoh',
      'language': 'id',
      'version': 1,
      'mirrors': ['https://komik.example'],
      'latest': {
        'path': '/terbaru?page={page}',
        'item': 'div[broken',
        'title': {'selector': '.judul'},
        'slug': {'selector': 'a', 'attr': 'href'},
      },
    });
    expect(() => SourceConfig.parse(bad), throwsA(isA<ConfigError>()));
  });
}

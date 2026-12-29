import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/adapters/kiryuu_adapter.dart';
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

SourceConfig _kiryuuConfig() => SourceConfig.parse(kKiryuuConfigJson);

void main() {
  test('config Kiryuu sah sesuai skema v1 dan identik dengan extensions/kiryuu.json',
      () {
    final config = _kiryuuConfig();
    expect(config.id, 'kiryuu');
    expect(config.name, 'Kiryuu');
    expect(config.language, 'id');
    expect(config.mirrors.map((u) => u.toString()), ['https://v8.kiryuu.to']);
    expect(config.headers['Referer'], '{mirror}/');
    expect(config.headers['Accept-Language'], 'id-ID,id;q=0.9,en;q=0.8');

    final file = File('../extensions/kiryuu.json');
    if (file.existsSync()) {
      final fromFile = SourceConfig.parse(file.readAsStringSync());
      expect(fromFile.id, config.id);
      expect(fromFile.mirrors, config.mirrors);
    }
  });

  test('getLatestUpdates parsing daftar, hasNext, dan fallback cover data-src/src',
      () async {
    final http =
        FakeSourceHttp((url, _) => _html(url, _fixture('kiryuu_latest.html')));
    final adapter = KiryuuAdapter(
      _kiryuuConfig(),
      http,
      regexRunner: _syncRegex,
    );

    final list = await adapter.getLatestUpdates(page: 2);
    expect(
      http.requests.single.url.toString(),
      'https://v8.kiryuu.to/manga/page/2/?order=update',
    );
    expect(http.requests.single.headers['Referer'], 'https://v8.kiryuu.to/');
    expect(
      http.requests.single.headers['Accept-Language'],
      'id-ID,id;q=0.9,en;q=0.8',
    );
    expect(list.hasNext, isTrue);
    expect(list.items.length, 2);
    expect(list.items.first.slug, 'youngest-on-top');
    expect(list.items.first.title, 'Youngest on Top');
    expect(list.items.first.latestChapter, 'Chapter 1');
    // Fallback ke src ketika data-src tidak ada
    expect(
      list.items.first.cover.toString(),
      'https://v8.kiryuu.to/wp-content/uploads/2026/12/b273cd1d-3b4b-43ac-bedf-1d80e8e43e24-320x480.webp',
    );
    // Mengutamakan data-src bila tersedia
    expect(list.items.last.slug, 'magic-emperor');
    expect(
      list.items.last.cover.toString(),
      'https://v8.kiryuu.to/wp-content/uploads/2021/03/magic-emperor-data-src.webp',
    );
  });

  test('searchComics mengirim POST form ke advanced_search dan memparsing hasil',
      () async {
    final http = FakeSourceHttp(
      (url, _) => _html(url, ''),
      onPostForm: (url, fields, headers) =>
          _html(url, _fixture('kiryuu_search.html')),
    );
    final adapter = KiryuuAdapter(
      _kiryuuConfig(),
      http,
      regexRunner: _syncRegex,
    );

    final result = await adapter.searchComics('one piece', page: 1);
    final req = http.requests.single;
    expect(req.method, 'POST');
    expect(
      req.url.toString(),
      'https://v8.kiryuu.to/wp-admin/admin-ajax.php?action=advanced_search',
    );
    expect(req.body, {
      'query': 'one piece',
      'page': '1',
      'orderby': 'popular',
      'order': 'desc',
    });
    expect(req.headers['Referer'], 'https://v8.kiryuu.to/');
    expect(result.items.map((e) => e.slug), ['one-piece', 'one-piece-ace-story']);
    expect(result.items.first.title, 'One Piece');
    expect(result.items.first.latestChapter, 'Chapter 1203');
    expect(
      result.items.last.cover.toString(),
      'https://v8.kiryuu.to/wp-content/uploads/2021/03/ace-story-data-src.jpg',
    );
  });

  test('getPopular memakai endpoint admin-ajax dan parsing kartu horizontal',
      () async {
    final http =
        FakeSourceHttp((url, _) => _html(url, _fixture('kiryuu_search.html')));
    final adapter = KiryuuAdapter(
      _kiryuuConfig(),
      http,
      regexRunner: _syncRegex,
    );

    final result = await adapter.getPopular(page: 1);
    expect(
      http.requests.single.url.toString(),
      'https://v8.kiryuu.to/wp-admin/admin-ajax.php?action=advanced_search&page=1&orderby=popular&order=desc',
    );
    expect(result.items.first.title, 'One Piece');
  });

  test('getComicDetail membaca judul, sampul asli, sinopsis penuh, status JSON-LD, dan genre',
      () async {
    final http =
        FakeSourceHttp((url, _) => _html(url, _fixture('kiryuu_detail.html')));
    final adapter = KiryuuAdapter(
      _kiryuuConfig(),
      http,
      regexRunner: _syncRegex,
    );

    final detail = await adapter.getComicDetail('youngest-on-top');
    expect(detail.title, 'Youngest on Top');
    // Harus mengambil poster di itemprop="image", bukan background blur.
    expect(
      detail.cover.toString(),
      'https://v8.kiryuu.to/wp-content/uploads/2026/12/b273cd1d-3b4b-43ac-bedf-1d80e8e43e24-768x1152.webp',
    );
    expect(detail.description, contains('baterai kekuatan suci'));
    expect(detail.status, 'Ongoing');
    expect(detail.genres, ['Comedy', 'Fantasy', 'Romance']);
  });

  test('getChapters membaca slug lengkap, judul, nomor, dan tanggal ISO',
      () async {
    final http =
        FakeSourceHttp((url, _) => _html(url, _fixture('kiryuu_detail.html')));
    final adapter = KiryuuAdapter(
      _kiryuuConfig(),
      http,
      regexRunner: _syncRegex,
    );

    final chapters = await adapter.getChapters('youngest-on-top');
    expect(chapters.map((c) => c.slug), [
      'youngest-on-top/chapter-2.854399',
      'youngest-on-top/chapter-1.854322',
    ]);
    expect(chapters.first.title, 'Chapter 2');
    expect(chapters.first.number, 2);
    expect(chapters.last.date?.toUtc(), DateTime.utc(2026, 12, 26, 1, 20, 39));
  });

  test('getChapterPages mengabaikan iklan di luar reader, dukung fallback attr, dan kirim Referer',
      () async {
    final http =
        FakeSourceHttp((url, _) => _html(url, _fixture('kiryuu_pages.html')));
    final adapter = KiryuuAdapter(
      _kiryuuConfig(),
      http,
      regexRunner: _syncRegex,
    );

    final pages = await adapter.getChapterPages('youngest-on-top/chapter-1.854322');
    expect(pages.length, 3);
    expect(pages[0].url.toString(), 'https://cdn.kiryuu.io/img/Y/youngest-on-top/1/1.webp');
    expect(pages[1].url.toString(), 'https://cdn.kiryuu.io/img/Y/youngest-on-top/1/2.webp');
    expect(pages[2].url.toString(), 'https://cdn.kiryuu.io/img/Y/youngest-on-top/1/3.webp');
    expect(pages[0].headers['Referer'], 'https://v8.kiryuu.to/');
    expect(pages[0].headers['Accept-Language'], 'id-ID,id;q=0.9,en;q=0.8');
    expect(adapter.imageHeaders['Referer'], 'https://v8.kiryuu.to/');
  });

  test('ChallengeError dilempar ulang tanpa retry', () async {
    final http = FakeSourceHttp((url, _) => throw ChallengeError(url));
    final adapter = KiryuuAdapter(
      _kiryuuConfig(),
      http,
      regexRunner: _syncRegex,
    );

    await expectLater(
      adapter.getLatestUpdates(),
      throwsA(isA<ChallengeError>()),
    );
    expect(http.requests.length, 1);
  });
}

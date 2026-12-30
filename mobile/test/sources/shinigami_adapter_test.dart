import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/adapters/shinigami_adapter.dart';
import 'package:risuumik/sources/net/source_http.dart';
import 'package:risuumik/sources/source_error.dart';

class _MapSourceHttp implements SourceHttp {
  _MapSourceHttp(this.routes);

  final Map<String, Object> routes;
  final requested = <({Uri url, Map<String, String> headers})>[];

  @override
  Future<SourceResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
  }) async {
    requested.add((url: url, headers: Map.of(headers)));
    final body = routes[url.toString()];
    if (body == null) {
      throw NotFoundError('Tidak ditemukan: $url');
    }
    if (body is SourceError) throw body;
    return SourceResponse(
      status: 200,
      headers: const {
        'content-type': ['application/json; charset=utf-8'],
      },
      bytes: Uint8List.fromList(utf8.encode(body as String)),
      url: url,
    );
  }

  @override
  Future<SourceResponse> postForm(
    Uri url,
    Map<String, String> fields, {
    Map<String, String> headers = const {},
  }) =>
      throw UnimplementedError();

  @override
  Future<SourceResponse> postJson(
    Uri url,
    Object body, {
    Map<String, String> headers = const {},
  }) =>
      throw UnimplementedError();
}

void main() {
  const mangaId = '943af057-0f0d-4fcc-8d04-aa5988db65a2';
  const chapterId = '780ed6a6-3ff1-4c14-b90d-0f6b63486828';

  test('latest, popular, dan search mem-parse JSON API Shinigami nyata',
      () async {
    final listJson = jsonEncode({
      'retcode': 0,
      'message': 'success',
      'meta': {'has_next': true, 'limit': 12, 'offset': 0},
      'data': [
        {
          'manga_id': mangaId,
          'title': "The World's Greatest Jegal Academy",
          'cover_image_url':
              'https://cdn.shinigami.gg/thumbnail/cover/banner_1795920020217_idn6eg.jpg',
          'cover_portrait_url': '',
          'latest_chapter_number': 20,
        },
        {
          'manga_id': 'm-2',
          'title': 'Demonic Emperor',
          'cover_image_url': 'https://cdn.shinigami.gg/cover.jpg',
          'cover_portrait_url': 'https://cdn.shinigami.gg/portrait.jpg',
          'latest_chapter_number': 954,
        },
      ],
    });

    final http = _MapSourceHttp({
      'https://api.shinigami.io/v1/manga/list?type=project&page=1&sort=latest&sort_order=desc':
          listJson,
      'https://api.shinigami.io/v1/manga/list?type=project&page=1&sort=popularity&sort_order=desc':
          listJson,
      'https://api.shinigami.io/v1/manga/list?q=jegal&page=1': listJson,
    });
    final adapter = ShinigamiAdapter(http);

    final latest = await adapter.getLatestUpdates(page: 1);
    expect(latest.hasNext, isTrue);
    expect(latest.items.length, 2);
    expect(latest.items.first.slug, mangaId);
    expect(latest.items.first.latestChapter, 'Ch. 20');
    expect(
      latest.items.first.cover.toString(),
      'https://cdn.shinigami.gg/thumbnail/cover/banner_1795920020217_idn6eg.jpg',
    );
    // cover_portrait_url diprioritaskan bila tidak kosong.
    expect(
      latest.items.last.cover.toString(),
      'https://cdn.shinigami.gg/portrait.jpg',
    );

    final popular = await adapter.getPopular(page: 1);
    expect(popular.items.length, 2);

    final search = await adapter.searchComics('jegal', page: 1);
    expect(search.items.length, 2);

    expect(http.requested.first.headers['Origin'], 'https://s2.shinigami.mx');
    expect(http.requested.first.headers['Referer'], 'https://s2.shinigami.mx/');
  });

  test('detail komik mem-parse metadata, taxonomy, dan status', () async {
    final http = _MapSourceHttp({
      'https://api.shinigami.io/v1/manga/detail/$mangaId': jsonEncode({
        'retcode': 0,
        'message': 'success',
        'data': {
          'manga_id': mangaId,
          'title': "The World's Greatest Jegal Academy",
          'description': 'Sinopsis uji.',
          'status': 1,
          'cover_image_url': 'https://cdn.shinigami.gg/banner.jpg',
          'cover_portrait_url': '',
          'taxonomy': {
            'Artist': [
              {'name': 'Comic Life'},
            ],
            'Author': [
              {'name': 'Baekbo'},
            ],
            'Format': [
              {'name': 'Manhwa'},
            ],
            'Genre': [
              {'name': 'Action'},
              {'name': 'Murim'},
            ],
          },
        },
      }),
    });
    final adapter = ShinigamiAdapter(http);

    final detail = await adapter.getComicDetail(mangaId);
    expect(detail.title, "The World's Greatest Jegal Academy");
    expect(detail.status, 'ongoing');
    expect(detail.type, 'Manhwa');
    expect(detail.author, 'Baekbo');
    expect(detail.artist, 'Comic Life');
    expect(detail.genres, ['Action', 'Murim']);
  });

  test('getChapters mengikuti pagination cursor hingga selesai', () async {
    final http = _MapSourceHttp({
      'https://api.shinigami.io/v1/chapter/$mangaId/list?sort_by=chapter_number&sort_order=desc':
          jsonEncode({
        'retcode': 0,
        'meta': {'has_next': true, 'next_cursor': 'cur-1'},
        'data': [
          {
            'chapter_id': chapterId,
            'chapter_title': '',
            'chapter_number': 20,
            'release_date': '2026-12-30T02:31:40Z',
          },
        ],
      }),
      'https://api.shinigami.io/v1/chapter/$mangaId/list?sort_by=chapter_number&sort_order=desc&cursor=cur-1':
          jsonEncode({
        'retcode': 0,
        'meta': {'has_next': false},
        'data': [
          {
            'chapter_id': 'ch-1',
            'chapter_title': 'Awal',
            'chapter_number': 1,
            'release_date': '2026-11-23T14:30:32Z',
          },
        ],
      }),
    });
    final adapter = ShinigamiAdapter(http);

    final chapters = await adapter.getChapters(mangaId);
    expect(chapters.length, 2);
    expect(chapters.first.slug, chapterId);
    expect(chapters.first.title, 'Chapter 20');
    expect(chapters.last.title, 'Awal');
  });

  test('getChapterPages membentuk URL gambar lengkap beserta header Referer',
      () async {
    final http = _MapSourceHttp({
      'https://api.shinigami.io/v1/chapter/detail/$chapterId': jsonEncode({
        'retcode': 0,
        'data': {
          'chapter_id': chapterId,
          'base_url': 'https://cdn.shinigami.gg',
          'chapter': {
            'path': '/chapter/manga_$mangaId/chapter_$chapterId/',
            'data': ['page-0001.jpg', 'page-0002.png'],
          },
        },
      }),
    });
    final adapter = ShinigamiAdapter(http);

    final pages = await adapter.getChapterPages(chapterId);
    expect(pages.length, 2);
    expect(
      pages.first.url.toString(),
      'https://cdn.shinigami.gg/chapter/manga_$mangaId/chapter_$chapterId/page-0001.jpg',
    );
    expect(pages.first.headers['Referer'], 'https://s2.shinigami.mx/');
  });

  test('ChallengeError diteruskan ke UI agar tombol Verifikasi muncul',
      () async {
    final uri = Uri.parse(
      'https://api.shinigami.io/v1/manga/list?type=project&page=1&sort=latest&sort_order=desc',
    );
    final http = _MapSourceHttp({
      uri.toString(): ChallengeError(uri),
    });
    final adapter = ShinigamiAdapter(http);

    await expectLater(
      adapter.getLatestUpdates(page: 1),
      throwsA(isA<ChallengeError>()),
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/app_version.dart';
import 'package:risuumik/sources/adapters/mangadex_adapter.dart';
import 'package:risuumik/sources/source_error.dart';

import 'fake_source_http.dart';

Map<String, dynamic> _mangaItem(
  String id, {
  required Map<String, String> title,
  String? coverFile,
  String? lastChapter,
}) =>
    {
      'id': id,
      'type': 'manga',
      'attributes': {
        'title': title,
        'description': {'en': 'Deskripsi $id'},
        'status': 'ongoing',
        'lastChapter': lastChapter,
        'tags': [
          {
            'attributes': {
              'name': {'en': 'Action'}
            }
          }
        ],
      },
      'relationships': [
        if (coverFile != null)
          {
            'type': 'cover_art',
            'attributes': {'fileName': coverFile},
          }
      ],
    };

Map<String, dynamic> _chapterItem(
  String id, {
  String? chapter,
  String? title,
  String lang = 'id',
  String publishAt = '2026-12-01T10:00:00+00:00',
  String? group,
}) =>
    {
      'id': id,
      'type': 'chapter',
      'attributes': {
        'chapter': chapter,
        'title': title,
        'translatedLanguage': lang,
        'publishAt': publishAt,
      },
      'relationships': [
        if (group != null)
          {
            'type': 'scanlation_group',
            'attributes': {'name': group},
          }
      ],
    };

void main() {
  test('daftar terbaru, populer, rating aman, cover, dan fallback judul',
      () async {
    final http = FakeSourceHttp((url, headers) {
      expect(headers['User-Agent'], 'RisuuMik/$kAppVersion');
      expect(url.queryParametersAll['contentRating[]'], ['safe', 'suggestive']);
      expect(url.queryParametersAll['includes[]'], ['cover_art']);
      return FakeSourceHttp.json(url, {
        'total': 3,
        'data': [
          _mangaItem('m1',
              title: {'en': 'English', 'id': 'Indonesia'},
              coverFile: 'c1.png',
              lastChapter: '12'),
          _mangaItem('m2', title: {'en': 'Only EN'}),
          _mangaItem('m3', title: {'ja-ro': 'Romaji'}),
        ],
      });
    });

    final adapter = MangaDexAdapter(http, wait: (_) async {});
    expect(adapter.id, 'mangadex');

    final latest = await adapter.getLatestUpdates();
    expect(
      http.requests.first.url.queryParameters['order[latestUploadedChapter]'],
      'desc',
    );
    expect(latest.items.map((e) => e.title),
        ['Indonesia', 'Only EN', 'Romaji']);
    expect(
      latest.items.first.cover.toString(),
      'https://uploads.mangadex.org/covers/m1/c1.png.256.jpg',
    );
    expect(latest.items.first.latestChapter, '12');

    await adapter.getPopular();
    expect(
      http.requests.last.url.queryParameters['order[followedCount]'],
      'desc',
    );
  });

  test('offset tidak melewati 10000', () async {
    final http = FakeSourceHttp((url, _) => FakeSourceHttp.json(url, {
          'total': 50000,
          'data': const [],
        }));
    final adapter = MangaDexAdapter(http, wait: (_) async {});
    final result = await adapter.getLatestUpdates(page: 500);
    expect(result.items, isEmpty);
    expect(result.hasNext, isFalse);
    expect(http.requests, isEmpty);
  });

  test('feed dua halaman digabung, terbaru dulu, dan group terisi', () async {
    final http = FakeSourceHttp((url, _) {
      final offset = url.queryParameters['offset'];
      if (offset == '0') {
        return FakeSourceHttp.json(url, {
          'total': 101,
          'data': [
            _chapterItem('c-none',
                chapter: null,
                title: 'Oneshot',
                publishAt: '2026-12-05T00:00:00+00:00'),
            _chapterItem('c-10',
                chapter: '10',
                title: 'Sepuluh',
                group: 'Tim A',
                publishAt: '2026-12-01T00:00:00+00:00'),
          ],
        });
      }
      return FakeSourceHttp.json(url, {
        'total': 101,
        'data': [
          _chapterItem('c-10-5',
              chapter: '10.5',
              title: 'Bonus',
              lang: 'en',
              group: 'Tim B',
              publishAt: '2026-12-02T00:00:00+00:00'),
        ],
      });
    });

    final adapter = MangaDexAdapter(http, wait: (_) async {});
    final chapters = await adapter.getChapters('m1');

    expect(http.requests.length, 2);
    expect(chapters.map((c) => c.slug), ['c-10-5', 'c-10', 'c-none']);
    expect(chapters.first.number, 10.5);
    expect(chapters.first.scanlationGroup, 'Tim B');
    expect(chapters[1].scanlationGroup, 'Tim A');
    expect(chapters.last.number, isNull);
  });

  test('chapter externalUrl dengan 0 halaman melempar UnsupportedSourceError',
      () async {
    final http = FakeSourceHttp((url, _) => FakeSourceHttp.json(url, {
          'data': {
            'id': 'ext1',
            'attributes': {
              'externalUrl': 'https://publisher.example/ch1',
              'pages': 0,
            },
          },
        }));

    final adapter = MangaDexAdapter(http, wait: (_) async {});
    expect(
      () => adapter.getChapterPages('ext1'),
      throwsA(isA<UnsupportedSourceError>()),
    );
  });

  test('getChapterPages membangun URL gambar dan reportImage hanya non-mangadex',
      () async {
    final http = FakeSourceHttp((url, _) {
      if (url.path == '/chapter/ch1') {
        return FakeSourceHttp.json(url, {
          'data': {
            'id': 'ch1',
            'attributes': {'externalUrl': null, 'pages': 2},
          },
        });
      }
      return FakeSourceHttp.json(url, {
        'baseUrl': 'https://node.mangadex.network',
        'chapter': {
          'hash': 'abc123',
          'data': ['1.jpg', '2.jpg'],
        },
      });
    });

    final adapter = MangaDexAdapter(http, wait: (_) async {});
    final pages = await adapter.getChapterPages('ch1');
    expect(pages.length, 2);
    expect(
      pages.first.url.toString(),
      'https://node.mangadex.network/data/abc123/1.jpg',
    );

    await adapter.reportImage(
      Uri.parse('https://uploads.mangadex.org/data/abc/1.jpg'),
      success: true,
      bytes: 1000,
      duration: const Duration(milliseconds: 50),
    );
    expect(http.requests.where((r) => r.method == 'POST'), isEmpty);

    await adapter.reportImage(
      pages.first.url,
      success: true,
      bytes: 2048,
      duration: const Duration(milliseconds: 120),
    );
    final posts = http.requests.where((r) => r.method == 'POST').toList();
    expect(posts.length, 1);
    expect(posts.first.url.toString(), 'https://api.mangadex.network/report');
  });
}

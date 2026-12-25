import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/adapters/mangadex_adapter.dart';

import '../sources/fake_source_http.dart';

void main() {
  test('detail membaca author, artist, dan tipe', () async {
    final http = FakeSourceHttp((url, _) => FakeSourceHttp.json(url, {
          'data': {
            'id': 'm1',
            'attributes': {
              'title': {'en': 'Judul'},
              'originalLanguage': 'ko',
            },
            'relationships': [
              {
                'type': 'author',
                'attributes': {'name': 'Penulis'},
              },
            ],
          },
        }));
    final detail = await MangaDexAdapter(http).getComicDetail('m1');
    expect(detail.author, 'Penulis');
    expect(detail.artist, isNull);
    expect(detail.type, 'Manhwa');
  });

  test('statistik membaca rating dan pengikut', () async {
    final http = FakeSourceHttp((url, _) => FakeSourceHttp.json(url, {
          'statistics': {
            'm1': {
              'rating': {'average': 8.1, 'bayesian': 7.9},
              'follows': 1200,
            },
          },
        }));
    final stats = await MangaDexAdapter(http).getStats('m1');
    expect(stats.rating, 7.9);
    expect(stats.followers, 1200);
  });

  test('statistik kosong menjadi null', () async {
    final http = FakeSourceHttp(
      (url, _) => FakeSourceHttp.json(url, const {'statistics': {}}),
    );
    final stats = await MangaDexAdapter(http).getStats('m1');
    expect(stats.rating, isNull);
    expect(stats.followers, isNull);
  });
}

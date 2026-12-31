import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/home_feed.dart';
import 'package:risuumik/sources/models.dart';
import 'package:risuumik/sources/source_adapter.dart';
import 'package:risuumik/sources/source_error.dart';

class _FakeFeedAdapter implements ComicSourceAdapter {
  _FakeFeedAdapter(
    this.id, {
    Future<ComicList> Function(int page)? onPopular,
    Future<ComicList> Function(int page)? onLatest,
  })  : _onPopular = onPopular,
        _onLatest = onLatest;

  @override
  final String id;
  final Future<ComicList> Function(int page)? _onPopular;
  final Future<ComicList> Function(int page)? _onLatest;

  int popularCalls = 0;
  int latestCalls = 0;

  @override
  String get name => id;

  @override
  String get language => 'id';

  @override
  Uri get baseUrl => Uri.https('$id.example', '/');

  @override
  Uri? get iconUrl => null;

  @override
  bool get supportsLatest => true;

  @override
  bool get supportsSchedule => false;

  @override
  ContentType get contentType => ContentType.comic;

  @override
  Future<ComicList> getPopular({int page = 1}) async {
    popularCalls++;
    final onPopular = _onPopular;
    if (onPopular != null) return onPopular(page);
    return const ComicList(items: []);
  }

  @override
  Future<ComicList> getLatestUpdates({int page = 1}) async {
    latestCalls++;
    final onLatest = _onLatest;
    if (onLatest != null) return onLatest(page);
    return const ComicList(items: []);
  }

  @override
  Future<ComicList> searchComics(String query, {int page = 1}) async =>
      const ComicList(items: []);

  @override
  Future<ComicDetail> getComicDetail(String comicSlug) =>
      throw const UnsupportedSourceError();

  @override
  Future<List<ComicChapter>> getChapters(String comicSlug) async => const [];

  @override
  Future<List<ComicPage>> getChapterPages(String chapterSlug) async => const [];
}

class _CustomRankingAdapter extends _FakeFeedAdapter implements RankingSource {
  _CustomRankingAdapter(
    super.id, {
    required this.onRanking,
    required this.onSpotlight,
  });

  final Future<ComicList> Function(RankingTab tab, int page) onRanking;
  final Future<List<ComicSummary>> Function(int limit) onSpotlight;

  @override
  Future<ComicList> getRanking(RankingTab tab, {int page = 1}) =>
      onRanking(tab, page);

  @override
  Future<List<ComicSummary>> getSpotlight({int limit = 10}) =>
      onSpotlight(limit);
}

ComicSummary _comic(String sourceId, String slug, String title) =>
    ComicSummary(sourceId: sourceId, slug: slug, title: title);

void main() {
  test('interleaveAndDedup menyelang-seling dan deduplikasi judul ternormalisasi',
      () {
    final merged = interleaveAndDedup(
      [
        [
          _comic('shinigami', 's1', 'Solo Leveling!'),
          _comic('shinigami', 's2', 'Tower of God'),
        ],
        [
          _comic('kiryuu', 'k1', 'solo-leveling'),
          _comic('kiryuu', 'k2', 'Omniscient Reader'),
        ],
      ],
      limit: 3,
    );

    expect(merged.map((e) => '${e.sourceId}:${e.slug}').toList(), [
      'shinigami:s1',
      'kiryuu:k2',
      'shinigami:s2',
    ]);
  });

  test('prioritas non-MangaDex: mangadex tidak dipanggil bila ada sumber utama berhasil',
      () async {
    final shinigami = _FakeFeedAdapter(
      'shinigami',
      onPopular: (_) async => ComicList(
        items: [_comic('shinigami', 's1', 'Judul A')],
      ),
    );
    final kiryuu = _FakeFeedAdapter(
      'kiryuu',
      onPopular: (_) async => ComicList(
        items: [_comic('kiryuu', 'k1', 'Judul B')],
      ),
    );
    final mangadex = _FakeFeedAdapter(
      'mangadex',
      onPopular: (_) async => ComicList(
        items: [_comic('mangadex', 'm1', 'Judul M')],
      ),
    );

    final result = await loadHomeSpotlight([shinigami, kiryuu, mangadex]);

    expect(result.usedFallback, isFalse);
    expect(result.failures, isEmpty);
    expect(result.items.map((e) => e.sourceId).toList(), ['shinigami', 'kiryuu']);
    expect(mangadex.popularCalls, 0);
  });

  test('partial failure: satu sumber non-MangaDex gagal tidak memicu fallback mangadex',
      () async {
    final shinigami = _FakeFeedAdapter(
      'shinigami',
      onLatest: (_) async => throw const RateLimitError(),
    );
    final kiryuu = _FakeFeedAdapter(
      'kiryuu',
      onLatest: (_) async => ComicList(
        items: [_comic('kiryuu', 'k1', 'Update Harian')],
      ),
    );
    final mangadex = _FakeFeedAdapter(
      'mangadex',
      onLatest: (_) async => ComicList(
        items: [_comic('mangadex', 'm1', 'Fallback Harian')],
      ),
    );

    final result = await loadHomeRanking(
      [shinigami, kiryuu, mangadex],
      RankingTab.daily,
    );

    expect(result.usedFallback, isFalse);
    expect(result.failures['shinigami'], isA<RateLimitError>());
    expect(result.items.map((e) => e.sourceId).toList(), ['kiryuu']);
    expect(mangadex.latestCalls, 0);
  });

  test('fallback darurat: semua sumber non-MangaDex gagal/kosong memanggil mangadex',
      () async {
    final shinigami = _FakeFeedAdapter(
      'shinigami',
      onPopular: (_) => Completer<ComicList>().future,
    );
    final kiryuu = _FakeFeedAdapter(
      'kiryuu',
      onPopular: (_) async => const ComicList(items: []),
    );
    final mangadex = _FakeFeedAdapter(
      'mangadex',
      onPopular: (_) async => ComicList(
        items: [_comic('mangadex', 'm1', 'Darurat MangaDex')],
      ),
    );

    final result = await loadHomeRanking(
      [shinigami, kiryuu, mangadex],
      RankingTab.allTime,
      timeout: const Duration(milliseconds: 50),
    );

    expect(result.usedFallback, isTrue);
    expect(result.failures['shinigami'], isA<NetworkError>());
    expect(result.items.single.sourceId, 'mangadex');
    expect(mangadex.popularCalls, 1);
  });

  test('RankingSource dipakai bila tersedia dan fallback bila tidak', () async {
    final custom = _CustomRankingAdapter(
      'shinigami',
      onRanking: (tab, _) async => ComicList(
        items: [_comic('shinigami', 'r1', 'Custom ${tab.name}')],
      ),
      onSpotlight: (limit) async => [
        _comic('shinigami', 'sp1', 'Spot $limit'),
      ],
    );
    final fallbackOnly = _FakeFeedAdapter(
      'kiryuu',
      onLatest: (_) async => ComicList(
        items: [_comic('kiryuu', 'l1', 'Latest Kiryuu')],
      ),
    );

    final ranking = await loadHomeRanking(
      [custom, fallbackOnly],
      RankingTab.daily,
    );
    final spotlight = await loadHomeSpotlight([custom], limit: 6);

    expect(ranking.items.map((e) => e.title).toList(), [
      'Custom daily',
      'Latest Kiryuu',
    ]);
    expect(custom.latestCalls, 0);
    expect(fallbackOnly.latestCalls, 1);
    expect(spotlight.items.single.title, 'Spot 6');
  });
}

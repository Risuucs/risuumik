import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/models.dart';
import 'package:risuumik/sources/source_adapter.dart';
import 'package:risuumik/sources/source_error.dart';
import 'package:risuumik/sources/source_manager.dart';
import 'package:risuumik/sources/title_match.dart';

class _FakeAdapter implements ComicSourceAdapter {
  _FakeAdapter(this.id, this._onSearch);

  @override
  final String id;
  final Future<ComicList> Function(String query) _onSearch;
  int calls = 0;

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
  Future<ComicList> searchComics(String query, {int page = 1}) {
    calls++;
    return _onSearch(query);
  }

  @override
  Future<ComicList> getLatestUpdates({int page = 1}) async =>
      const ComicList(items: []);

  @override
  Future<ComicList> getPopular({int page = 1}) async =>
      const ComicList(items: []);

  @override
  Future<ComicDetail> getComicDetail(String comicSlug) =>
      throw const UnsupportedSourceError();

  @override
  Future<List<ComicChapter>> getChapters(String comicSlug) async => const [];

  @override
  Future<List<ComicPage>> getChapterPages(String chapterSlug) async => const [];
}

ComicSummary _comic(String sourceId, String slug, String title) =>
    ComicSummary(sourceId: sourceId, slug: slug, title: title);

void main() {
  test('pencocokan judul: tanda baca disatukan, angka dan kata beda dipisah',
      () {
    expect(normalizeTitle('One-Hour Hero!'), 'one hour hero');
    expect(
      titleSimilarity('One-Hour Hero!', 'one hour hero'),
      greaterThanOrEqualTo(kTitleMatchThreshold),
    );
    expect(titleSimilarity('Hero', 'Hero 2'), 0);
    expect(
      titleSimilarity('Solo Farming', 'Solo Leveling'),
      lessThan(kTitleMatchThreshold),
    );
  });

  test('search mengelompokkan judul mirip dan memisahkan judul berbeda',
      () async {
    final a = _FakeAdapter(
      'a',
      (_) async => ComicList(items: [
        _comic('a', 's1', 'One-Hour Hero!'),
        _comic('a', 's2', 'Hero'),
        _comic('a', 's3', 'Solo Farming'),
      ]),
    );
    final b = _FakeAdapter(
      'b',
      (_) async => ComicList(items: [
        _comic('b', 't1', 'one hour hero'),
        _comic('b', 't2', 'Hero 2'),
        _comic('b', 't3', 'Solo Leveling'),
      ]),
    );

    final manager = SourceManagerService(() => [a, b]);
    final result = await manager.search('hero');

    expect(result.failures, isEmpty);
    expect(result.groups.length, 5);
    expect(result.groups.first.entries.map((e) => e.sourceId), ['a', 'b']);
  });

  test('sumber error dan timeout tidak menggagalkan sumber lain', () async {
    final ok = _FakeAdapter(
      'ok',
      (_) async => ComicList(items: [_comic('ok', 'c1', 'Judul Aman')]),
    );
    final fail = _FakeAdapter(
      'fail',
      (_) async => throw const RateLimitError(),
    );
    final slow = _FakeAdapter(
      'slow',
      (_) => Completer<ComicList>().future,
    );

    final manager = SourceManagerService(
      () => [ok, fail, slow],
      timeout: const Duration(milliseconds: 50),
    );
    final result = await manager.search('aman');

    expect(result.groups.length, 1);
    expect(result.groups.first.entries.single.sourceId, 'ok');
    expect(result.failures.keys, containsAll(['fail', 'slow']));
    expect(result.failures['fail'], isA<RateLimitError>());
    expect(result.failures['slow'], isA<NetworkError>());
  });

  test('permintaan pencarian berjalan paralel', () async {
    final gate = Completer<void>();
    var started = 0;

    Future<ComicList> waitGate(String _) async {
      started++;
      if (started == 2) gate.complete();
      await gate.future;
      return const ComicList(items: []);
    }

    final a = _FakeAdapter('a', waitGate);
    final b = _FakeAdapter('b', waitGate);
    final manager = SourceManagerService(() => [a, b]);

    await manager.search('paralel').timeout(const Duration(seconds: 2));
    expect(started, 2);
  });

  test('findAlternatives mengembalikan satu hasil terbaik per sumber selain asal',
      () async {
    final origin = _FakeAdapter(
      'origin',
      (_) async => ComicList(items: [_comic('origin', 'o1', 'One-Hour Hero')]),
    );
    final alt1 = _FakeAdapter(
      'alt1',
      (_) async => ComicList(items: [
        _comic('alt1', 'x1', 'One Hour Hero'),
        _comic('alt1', 'x2', 'One Hour Heroine'),
      ]),
    );
    final alt2 = _FakeAdapter(
      'alt2',
      (_) async => ComicList(items: [_comic('alt2', 'y1', 'Solo Leveling')]),
    );

    final manager = SourceManagerService(() => [origin, alt1, alt2]);
    final alts = await manager.findAlternatives(
      'One-Hour Hero',
      excludeSourceId: 'origin',
    );

    expect(origin.calls, 0);
    expect(alts.length, 1);
    expect(alts.single.sourceId, 'alt1');
    expect(alts.single.slug, 'x1');
  });

  test('query kosong tidak memanggil sumber', () async {
    final a = _FakeAdapter('a', (_) async => const ComicList(items: []));
    final manager = SourceManagerService(() => [a]);
    final result = await manager.search('   ');
    expect(result.groups, isEmpty);
    expect(result.failures, isEmpty);
    expect(a.calls, 0);
  });
}

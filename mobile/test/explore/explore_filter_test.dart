import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/explore/explore_controller.dart';
import 'package:risuumik/features/explore/widgets/search_row.dart';
import 'package:risuumik/sources/adapters/mangadex_adapter.dart';
import 'package:risuumik/sources/models.dart';

import '../sources/fake_source_http.dart';

void main() {
  test('daftar genre Explore berisi tepat 25 pilihan standar', () {
    expect(kExploreGenres.length, 25);
    expect(kExploreGenres.toSet().length, 25);
    expect(kExploreGenres, containsAll(['Action', "Boys' Love", "Girls' Love", 'Isekai', 'Wuxia']));
  });

  test('ExploreQuery menghitung activeFilterCount dan copyWith reset null', () {
    const base = ExploreQuery(
      query: 'solo',
      sort: ExploreSort.rating,
      type: 'manhwa',
      status: 'ongoing',
      language: 'id',
      selectedGenres: ['Action', 'Fantasy'],
      activeSourceIds: ['mangadex'],
    );
    expect(base.activeFilterCount, 6);
    expect(base.hasActiveFilters, isTrue);

    final cleared = base.copyWith(type: null, status: null, language: null);
    expect(cleared.type, isNull);
    expect(cleared.status, isNull);
    expect(cleared.language, isNull);
    expect(cleared.selectedGenres, ['Action', 'Fantasy']);
    expect(cleared.activeFilterCount, 3);
  });

  test('MangaDexAdapter.getFilteredComics meneruskan semua parameter API',
      () async {
    final http = FakeSourceHttp((url, _) {
      if (url.path == '/manga/tag') {
        return FakeSourceHttp.json(url, {
          'data': [
            {
              'id': 'tag-action',
              'attributes': {
                'group': 'genre',
                'name': {'en': 'Action'},
              },
            },
            {
              'id': 'tag-isekai',
              'attributes': {
                'group': 'theme',
                'name': {'en': 'Isekai'},
              },
            },
          ],
        });
      }
      return FakeSourceHttp.json(url, {
        'total': 1,
        'data': [
          {
            'id': 'm1',
            'attributes': {
              'title': {'en': 'Filtered Comic'},
              'originalLanguage': 'zh',
              'status': 'completed',
              'availableTranslatedLanguages': ['id'],
              'tags': [
                {
                  'attributes': {
                    'name': {'en': 'Action'},
                  },
                },
              ],
            },
            'relationships': const [],
          },
        ],
      });
    });

    final adapter = MangaDexAdapter(http, wait: (_) async {});
    final result = await adapter.getFilteredComics(
      const ComicFilter(
        type: 'manhua',
        status: 'completed',
        language: 'id',
        genres: ['Action', 'Isekai'],
      ),
      orderKey: 'order[rating]',
      orderDir: 'desc',
    );

    expect(result.items.length, 1);
    expect(result.items.first.type, 'Manhua');
    expect(result.items.first.status, 'completed');
    expect(result.items.first.genres, ['Action']);
    expect(result.items.first.languages, ['id']);

    final listReq = http.requests.last.url;
    expect(listReq.path, '/manga');
    expect(listReq.queryParameters['order[rating]'], 'desc');
    expect(listReq.queryParameters['hasAvailableChapters'], 'true');
    expect(listReq.queryParametersAll['originalLanguage[]'], ['zh', 'zh-hk']);
    expect(listReq.queryParametersAll['status[]'], ['completed']);
    expect(listReq.queryParametersAll['availableTranslatedLanguage[]'], ['id']);
    expect(
      listReq.queryParametersAll['includedTags[]'],
      ['tag-action', 'tag-isekai'],
    );
  });

  test('applyClientSideFilter menyaring metadata yang ada tanpa membuang metadata kosong',
      () {
    const items = [
      ComicSummary(
        sourceId: 'shinigami',
        slug: 'a',
        title: 'Zeta',
        type: 'Manhwa',
        status: 'ongoing',
        genres: ['Action', 'Fantasy'],
        languages: ['id'],
      ),
      ComicSummary(
        sourceId: 'shinigami',
        slug: 'b',
        title: 'Alpha',
        type: 'Manga',
        status: 'completed',
        genres: ['Comedy'],
        languages: ['id'],
      ),
      ComicSummary(
        sourceId: 'kiryuu',
        slug: 'c',
        title: 'Beta',
      ),
    ];

    final filtered = applyClientSideFilter(
      items,
      filter: const ComicFilter(
        type: 'manhwa',
        status: 'ongoing',
        language: 'id',
        genres: ['Action'],
      ),
      sourceLanguage: 'id',
      sort: ExploreSort.title,
    );

    expect(filtered.map((e) => e.slug).toList(), ['c', 'a']);
  });

  testWidgets('ExploreFilterSheet menampilkan 25 genre, Reset, dan Terapkan',
      (tester) async {
    ExploreFilterDraft? applied;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExploreFilterSheet(
            key: const ValueKey('initial-sheet'),
            query: const ExploreQuery(
              type: 'manhwa',
              selectedGenres: ['Action'],
            ),
            activeSources: const [
              (id: 'mangadex', name: 'MangaDex'),
              (id: 'shinigami', name: 'Shinigami'),
            ],
            onApply: (draft) => applied = draft,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Manhwa'), findsOneWidget);
    expect(find.text('Ongoing'), findsOneWidget);
    expect(find.text('Tamat'), findsOneWidget);
    expect(find.text('Indonesia'), findsOneWidget);
    expect(find.text('Inggris'), findsOneWidget);
    expect(find.text('Shinigami'), findsOneWidget);

    await tester.ensureVisible(find.text('Wuxia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wuxia'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('filter-terapkan')));
    await tester.pumpAndSettle();

    expect(applied, isNotNull);
    expect(applied!.type, 'manhwa');
    expect(applied!.selectedGenres, ['Action', 'Wuxia']);

    // Uji tombol Reset.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExploreFilterSheet(
            key: const ValueKey('reset-sheet'),
            query: const ExploreQuery(
              sort: ExploreSort.title,
              type: 'manga',
              status: 'completed',
              language: 'en',
              selectedGenres: ['Comedy'],
              activeSourceIds: ['mangadex'],
            ),
            activeSources: const [
              (id: 'mangadex', name: 'MangaDex'),
            ],
            onApply: (draft) => applied = draft,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('filter-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-terapkan')));
    await tester.pumpAndSettle();

    expect(applied!.sort, ExploreSort.popular);
    expect(applied!.type, isNull);
    expect(applied!.status, isNull);
    expect(applied!.language, isNull);
    expect(applied!.selectedGenres, isEmpty);
    expect(applied!.activeSourceIds, isEmpty);
  });
}

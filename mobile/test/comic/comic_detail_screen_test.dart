import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/auth/providers.dart';
import 'package:risuumik/features/chat/chat_message.dart';
import 'package:risuumik/features/comic/comic_detail_screen.dart';
import 'package:risuumik/features/comic/comic_repository.dart';
import 'package:risuumik/features/comic/providers.dart';
import 'package:risuumik/features/library/library_screen.dart';
import 'package:risuumik/sources/models.dart';

import '../fakes.dart';

class _FakeComicRepository implements ComicRepository {
  var favorite = false;
  var category = 'reading';

  @override
  Future<void> setCategory(String u, String s, String slug, String value) async =>
      category = value;

  @override
  Future<List<HistoryEntry>> history(String userId) async => const [];

  @override
  Future<List<FavoriteComic>> favorites(String userId) async => [
        if (favorite)
          (
            sourceId: 'x',
            slug: 's',
            title: 'Judul Uji',
            cover: null,
            category: category,
          ),
      ];

  @override
  Future<bool> isFavorite(String userId, String sourceId, String slug) async =>
      favorite;

  @override
  Future<void> setFavorite(
    String userId,
    ComicDetail comic, {
    required bool favorite,
  }) async =>
      this.favorite = favorite;

  @override
  Future<LastRead?> lastRead(String u, String s, String slug) async =>
      (chapterSlug: 'c1', chapterNumber: 1.0);

  @override
  Future<void> saveProgress(
    String userId,
    ComicDetail comic,
    ComicChapter chapter, {
    required int page,
    required int totalPages,
  }) async {}

  @override
  Future<List<ChatMessage>> comments(String key, {double? chapter}) async =>
      const [];

  @override
  Future<void> addComment(
    String userId,
    String key,
    String content, {
    double? chapter,
  }) async {}

  @override
  Future<bool> awardExp(String s, String slug, String chapter) async => false;

  @override
  Future<int> lastPage(String u, String s, String slug, String c) async => 0;

  @override
  Future<void> deleteComment(String id) async {}
}

void main() {
  testWidgets('Status Baca: ubah status favorit', (tester) async {
    final repository = _FakeComicRepository()..favorite = true;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'u1')),
        comicRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(home: LibraryScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Status Baca'));
    await tester.pumpAndSettle();
    expect(find.text('Dibaca'), findsOneWidget);

    await tester.tap(find.byTooltip('Ubah status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(repository.category, 'completed');
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Dibaca'), findsNothing);
  });

  testWidgets('tab Favorit di Koleksi menampilkan favorit', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'u1')),
        comicRepositoryProvider
            .overrideWithValue(_FakeComicRepository()..favorite = true),
      ],
      child: const MaterialApp(home: LibraryScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Judul Uji'), findsOneWidget);
    expect(find.text('Belum ada favorit'), findsNothing);
  });

  testWidgets('progres terakhir dibaca dan simpan favorit', (tester) async {
    const ComicData data = (
      detail: ComicDetail(sourceId: 'x', slug: 's', title: 'Judul Uji'),
      chapters: [
        ComicChapter(slug: 'c2', title: 'Chapter 2', number: 2),
        ComicChapter(slug: 'c1', title: 'Chapter 1', number: 1),
      ],
      stats: ComicStats(rating: 7.9),
      sourceName: 'Sumber Uji',
    );
    final repository = _FakeComicRepository();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'u1')),
        comicRepositoryProvider.overrideWithValue(repository),
        comicProvider.overrideWith((ref, comic) async => data),
      ],
      child: const MaterialApp(
        home: ComicDetailScreen(sourceId: 'x', slug: 's'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('★ 7.9'), findsOneWidget);
    expect(find.text('Lanjut Membaca • Chapter 1'), findsOneWidget);

    await tester.tap(find.byTooltip('Favorit'));
    await tester.pumpAndSettle();
    expect(repository.favorite, isTrue);
  });
}

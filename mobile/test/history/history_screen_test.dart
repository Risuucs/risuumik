import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/auth/providers.dart';
import 'package:risuumik/features/comic/comic_repository.dart';
import 'package:risuumik/features/comic/providers.dart';
import 'package:risuumik/features/history/history_screen.dart';

import '../fakes.dart';

HistoryEntry _entry(String slug, String chapter) => (
      sourceId: 'x',
      slug: slug,
      title: 'Judul $slug',
      cover: null,
      chapterSlug: chapter,
      chapterTitle: 'Chapter $chapter',
      page: 2,
      totalPages: 10,
    );

class _FakeRepository extends Fake implements ComicRepository {
  @override
  Future<List<HistoryEntry>> history(String userId) async =>
      [_entry('a', '2'), _entry('b', '7'), _entry('a', '1')];
}

Widget _app(String? userId) => ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: userId)),
        comicRepositoryProvider.overrideWithValue(_FakeRepository()),
      ],
      child: const MaterialApp(home: HistoryScreen()),
    );

void main() {
  testWidgets('satu baris per komik, chapter terbaru', (tester) async {
    await tester.pumpWidget(_app('u1'));
    await tester.pumpAndSettle();
    expect(find.text('Judul a'), findsOneWidget);
    expect(find.text('Judul b'), findsOneWidget);
    expect(find.text('Chapter 2\nHalaman 3 dari 10'), findsOneWidget);
    expect(find.text('Chapter 1\nHalaman 3 dari 10'), findsNothing);
  });

  testWidgets('tamu melihat keadaan kosong', (tester) async {
    await tester.pumpWidget(_app(null));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada riwayat'), findsOneWidget);
  });
}

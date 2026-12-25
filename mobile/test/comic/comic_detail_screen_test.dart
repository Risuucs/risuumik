import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/comic/comic_detail_screen.dart';
import 'package:risuumik/features/comic/providers.dart';
import 'package:risuumik/sources/models.dart';

void main() {
  testWidgets('menampilkan judul, statistik, dan tombol mulai', (tester) async {
    const ComicData data = (
      detail: ComicDetail(sourceId: 'x', slug: 's', title: 'Judul Uji'),
      chapters: [
        ComicChapter(slug: 'c2', title: 'Chapter 2', number: 2),
        ComicChapter(slug: 'c1', title: 'Chapter 1', number: 1),
      ],
      stats: ComicStats(rating: 7.9),
      sourceName: 'Sumber Uji',
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        comicProvider.overrideWith((ref, comic) async => data),
      ],
      child: const MaterialApp(
        home: ComicDetailScreen(sourceId: 'x', slug: 's'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Judul Uji'), findsOneWidget);
    expect(find.textContaining('★ 7.9'), findsOneWidget);
    expect(find.text('Mulai Membaca • Chapter 1'), findsOneWidget);
  });
}

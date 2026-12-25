import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/comic/chapter_list.dart';
import 'package:risuumik/sources/models.dart';

ComicChapter _chapter(String slug, double? number, {String language = 'id'}) =>
    ComicChapter(
      slug: slug,
      title: 'Judul $slug',
      number: number,
      language: language,
    );

void main() {
  final chapters = [
    _chapter('c3', 3),
    _chapter('c2', 2),
    _chapter('c1', 1),
  ];

  test('nomor ganda memilih bahasa Indonesia', () {
    final result = uniqueChapters([
      _chapter('en2', 2, language: 'en'),
      _chapter('id2', 2),
      _chapter('en1', 1, language: 'en'),
      _chapter('x', null),
      _chapter('y', null),
    ]);
    expect(result.map((c) => c.slug), ['id2', 'en1', 'x', 'y']);
  });

  test('cari dan urutkan', () {
    expect(visibleChapters(chapters, query: 'chapter 2').single.slug, 'c2');
    expect(
      visibleChapters(chapters, newestFirst: false).map((c) => c.slug),
      ['c1', 'c2', 'c3'],
    );
  });

  test('label bab', () {
    expect(chapterLabel(_chapter('a', 12)), 'Chapter 12');
    expect(chapterLabel(_chapter('a', 12.5)), 'Chapter 12.5');
    expect(chapterLabel(_chapter('a', null)), 'Judul a');
  });

  test('progres baca', () {
    final progress = readingProgress(chapters, lastSlug: 'c1')!;
    expect(progress.remaining, 2);
    expect(progress.percent, 33);
    expect(
      readingProgress(chapters, lastSlug: 'lain', lastNumber: 3)!.percent,
      100,
    );
    expect(readingProgress(chapters), isNull);
    expect(readingProgress(const [], lastSlug: 'c1'), isNull);
  });
}

import '../../sources/models.dart';

/// Satu bab per nomor, utamakan bahasa Indonesia. Bab tanpa nomor dibiarkan.
/// Urutan masukan dipertahankan.
List<ComicChapter> uniqueChapters(List<ComicChapter> chapters) {
  final result = <ComicChapter>[];
  final positions = <double, int>{};
  for (final chapter in chapters) {
    final number = chapter.number;
    if (number == null) {
      result.add(chapter);
      continue;
    }
    final at = positions[number];
    if (at == null) {
      positions[number] = result.length;
      result.add(chapter);
    } else if (result[at].language != 'id' && chapter.language == 'id') {
      result[at] = chapter;
    }
  }
  return result;
}

/// Saring berdasarkan nomor atau judul. [newestFirst] mengikuti urutan sumber.
List<ComicChapter> visibleChapters(
  List<ComicChapter> chapters, {
  String query = '',
  bool newestFirst = true,
}) {
  final needle = query.trim().toLowerCase();
  final matches = [
    for (final c in chapters)
      if (needle.isEmpty ||
          c.title.toLowerCase().contains(needle) ||
          chapterLabel(c).toLowerCase().contains(needle))
        c,
  ];
  return newestFirst ? matches : matches.reversed.toList();
}

/// `Chapter 12`, `Chapter 12.5`, atau judul bila tanpa nomor.
String chapterLabel(ComicChapter chapter) {
  final number = chapter.number;
  if (number == null) return chapter.title;
  final text = number == number.truncateToDouble()
      ? number.toInt().toString()
      : number.toString();
  return 'Chapter $text';
}

class ReadingProgress {
  const ReadingProgress({
    required this.lastRead,
    required this.remaining,
    required this.percent,
  });

  final ComicChapter lastRead;

  /// Jumlah bab yang lebih baru dari bab terakhir dibaca.
  final int remaining;
  final int percent;
}

/// [chapters] terbaru dulu. Null bila belum pernah membaca.
/// Nomor dipakai bila slug tidak ada (mis. terakhir baca versi bahasa lain).
ReadingProgress? readingProgress(
  List<ComicChapter> chapters, {
  String? lastSlug,
  double? lastNumber,
}) {
  var index = chapters.indexWhere((c) => c.slug == lastSlug);
  if (index < 0 && lastNumber != null) {
    index = chapters.indexWhere((c) => c.number == lastNumber);
  }
  if (index < 0) return null;
  return ReadingProgress(
    lastRead: chapters[index],
    remaining: index,
    percent: ((chapters.length - index) * 100 / chapters.length).round(),
  );
}

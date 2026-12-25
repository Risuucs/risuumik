enum ContentType { comic, novel }

class ComicSummary {
  const ComicSummary({
    required this.sourceId,
    required this.slug,
    required this.title,
    this.cover,
    this.latestChapter,
  });

  final String sourceId;
  final String slug;
  final String title;
  final Uri? cover;
  final String? latestChapter;
}

class ComicDetail {
  const ComicDetail({
    required this.sourceId,
    required this.slug,
    required this.title,
    this.cover,
    this.description = '',
    this.status = '',
    this.genres = const [],
    this.author,
    this.artist,
    this.type,
  });

  final String sourceId;
  final String slug;
  final String title;
  final Uri? cover;
  final String description;
  final String status;
  final List<String> genres;
  final String? author;
  final String? artist;

  /// `Manga`, `Manhwa`, atau `Manhua`; null bila sumber tidak menyediakan.
  final String? type;
}

/// Statistik opsional. Nilai null berarti tidak ditampilkan.
class ComicStats {
  const ComicStats({this.rating, this.followers});

  /// Skala 0-10.
  final double? rating;
  final int? followers;
}

class ComicChapter {
  const ComicChapter({
    required this.slug,
    required this.title,
    this.number,
    this.date,
    this.language,
    this.scanlationGroup,
  });

  final String slug;
  final String title;
  final double? number;
  final DateTime? date;
  final String? language;
  final String? scanlationGroup;
}

class ComicPage {
  const ComicPage({
    required this.index,
    required this.url,
    this.headers = const {},
  });

  final int index;
  final Uri url;
  final Map<String, String> headers;
}

class ComicList {
  const ComicList({required this.items, this.hasNext = false});

  final List<ComicSummary> items;
  final bool hasNext;
}

/// Terbaru dulu: nomor turun, tanpa nomor di akhir, lalu tanggal turun.
int compareChapters(ComicChapter a, ComicChapter b) {
  final byNumber = _descending(a.number, b.number, (x, y) => x.compareTo(y));
  if (byNumber != 0) return byNumber;
  return _descending(a.date, b.date, (x, y) => x.compareTo(y));
}

/// null selalu di akhir.
int _descending<T>(T? a, T? b, int Function(T, T) compare) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return compare(b, a);
}

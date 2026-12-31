import 'models.dart';

/// Tab periode ranking untuk strip Beranda.
enum RankingTab { recommended, daily, weekly, allTime }

/// Kontrak semua sumber komik. Kegagalan dilempar sebagai `SourceError`.
abstract class ComicSourceAdapter {
  String get id;
  String get name;
  String get language;
  Uri get baseUrl;
  Uri? get iconUrl;
  bool get supportsLatest;
  bool get supportsSchedule;
  ContentType get contentType;

  Future<ComicList> getLatestUpdates({int page = 1});
  Future<ComicList> getPopular({int page = 1});
  Future<ComicList> searchComics(String query, {int page = 1});
  Future<ComicDetail> getComicDetail(String comicSlug);

  /// Daftar lengkap, terbaru dulu.
  Future<List<ComicChapter>> getChapters(String comicSlug);
  Future<List<ComicPage>> getChapterPages(String chapterSlug);
}

/// Kontrak opsional untuk sumber yang memiliki endpoint ranking/spotlight khusus.
/// Sumber yang belum mengimplementasikan kontrak ini otomatis memakai fallback
/// `getPopular()` / `getLatestUpdates()` melalui [ComicSourceRankingX].
abstract class RankingSource {
  Future<ComicList> getRanking(RankingTab tab, {int page = 1});
  Future<List<ComicSummary>> getSpotlight({int limit = 10});
}

extension ComicSourceRankingX on ComicSourceAdapter {
  Future<ComicList> getRankingOrFallback(RankingTab tab, {int page = 1}) {
    final self = this;
    if (self is RankingSource) {
      return self.getRanking(tab, page: page);
    }
    return switch (tab) {
      RankingTab.recommended => getPopular(page: page),
      RankingTab.daily => getLatestUpdates(page: page),
      RankingTab.weekly => getPopular(page: page),
      RankingTab.allTime => getPopular(page: page),
    };
  }

  Future<List<ComicSummary>> getSpotlightOrFallback({int limit = 10}) async {
    final safeLimit = limit < 0 ? 0 : limit;
    if (safeLimit == 0) return const [];
    final self = this;
    if (self is RankingSource) {
      return self.getSpotlight(limit: safeLimit);
    }
    final list = await getPopular(page: 1);
    return list.items.take(safeLimit).toList(growable: false);
  }
}

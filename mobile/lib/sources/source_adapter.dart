import 'models.dart';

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

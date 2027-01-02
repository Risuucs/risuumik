import 'dart:convert';

import '../models.dart';
import '../net/source_http.dart';
import '../source_adapter.dart';
import '../source_error.dart';

/// Portal komunitas resmi Shinigami untuk cek domain baca aktif.
const kShinigamiPortalUrl = 'https://shinigami.to/';

/// Base URL API publik Shinigami yang dipanggil SPA `s2.shinigami.mx`.
const kShinigamiApiBaseUrl = 'https://api.shinigami.io/v1';

/// Domain baca aktif Shinigami (diverifikasi dari `config.shinigami.gg`).
const kShinigamiWebBaseUrl = 'https://s2.shinigami.mx';

const _maxChapterPages = 100;

/// Adapter API JSON resmi yang digunakan frontend Shinigami (`s2.shinigami.mx`).
/// Menggunakan [SourceHttp] sehingga cookie/User-Agent hasil verifikasi manual
/// di `SourceCookieJar` otomatis ikut terkirim saat tersedia.
class ShinigamiAdapter implements ComicSourceAdapter, RankingSource {
  ShinigamiAdapter(
    this._http, {
    Uri? apiBaseUrl,
    Uri? webBaseUrl,
  })  : _apiBase = apiBaseUrl ?? Uri.parse(kShinigamiApiBaseUrl),
        _webBase = webBaseUrl ?? Uri.parse(kShinigamiWebBaseUrl);

  final SourceHttp _http;
  final Uri _apiBase;
  final Uri _webBase;

  @override
  String get id => 'shinigami';

  @override
  String get name => 'Shinigami';

  @override
  String get language => 'id';

  @override
  Uri get baseUrl => _webBase;

  @override
  Uri? get iconUrl => null;

  @override
  bool get supportsLatest => true;

  @override
  bool get supportsSchedule => false;

  @override
  ContentType get contentType => ContentType.comic;

  Map<String, String> get _headers => {
        'Origin': _webBase.origin,
        'Referer': '${_webBase.origin}/',
        'Accept-Language': 'id-ID,id;q=0.9,en;q=0.8',
      };

  Uri _apiUri(String path, [Map<String, String>? query]) {
    final base = _apiBase.toString().replaceFirst(RegExp(r'/+$'), '');
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$cleanPath');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _getJson(
    String path, [
    Map<String, String>? query,
  ]) async {
    final response = await _http.get(_apiUri(path, query), headers: _headers);
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ParseError('Format respons Shinigami tidak valid.');
      }
      final retcode = decoded['retcode'];
      if (retcode is num && retcode != 0) {
        throw ParseError(
          decoded['message'] is String
              ? decoded['message'] as String
              : 'Permintaan Shinigami gagal.',
        );
      }
      return decoded;
    } on FormatException {
      throw const ParseError('Gagal membaca JSON dari Shinigami.');
    }
  }

  Future<ComicList> _fetchList(Map<String, String> query) async {
    final json = await _getJson('/manga/list', query);
    final rawList = json['data'];
    if (rawList is! List) return const ComicList(items: []);
    final items = <ComicSummary>[];
    for (final entry in rawList) {
      if (entry is! Map<String, dynamic>) continue;
      final slug = (entry['manga_id'] ?? '').toString().trim();
      final title = (entry['title'] ?? '').toString().trim();
      if (slug.isEmpty || title.isEmpty) continue;
      final latestNum = entry['latest_chapter_number'];
      final latestLabel = latestNum != null ? 'Ch. $latestNum' : null;
      final taxonomy = entry['taxonomy'];
      final status = _mapStatus(entry['status']);
      items.add(
        ComicSummary(
          sourceId: id,
          slug: slug,
          title: title,
          cover: _pickCover(entry),
          latestChapter: latestLabel,
          type: _firstTaxonomyName(taxonomy, 'Format'),
          status: status.isEmpty ? null : status,
          genres: _taxonomyNames(taxonomy, 'Genre'),
          languages: const ['id'],
        ),
      );
    }
    final meta = json['meta'];
    final hasNext = meta is Map && meta['has_next'] == true;
    return ComicList(items: items, hasNext: hasNext);
  }

  @override
  Future<ComicList> getLatestUpdates({int page = 1}) => _fetchList({
        'type': 'project',
        'page': '$page',
        'sort': 'latest',
        'sort_order': 'desc',
      });

  @override
  Future<ComicList> getPopular({int page = 1}) => _fetchList({
        'type': 'project',
        'page': '$page',
        'sort': 'popularity',
        'sort_order': 'desc',
      });

  // Endpoint ranking periode khusus di api.shinigami.io/v1 belum terverifikasi;
  // sementara gunakan fallback aman ke getPopular()/getLatestUpdates().
  @override
  Future<ComicList> getRanking(RankingTab tab, {int page = 1}) => switch (tab) {
        RankingTab.recommended => getPopular(page: page),
        RankingTab.daily => getLatestUpdates(page: page),
        RankingTab.weekly => getPopular(page: page),
        RankingTab.allTime => getPopular(page: page),
      };

  @override
  Future<List<ComicSummary>> getSpotlight({int limit = 10}) async {
    final safeLimit = limit < 0 ? 0 : limit;
    if (safeLimit == 0) return const [];
    final list = await getPopular(page: 1);
    return list.items.take(safeLimit).toList(growable: false);
  }

  @override
  Future<ComicList> searchComics(String query, {int page = 1}) => _fetchList({
        'q': query.trim(),
        'page': '$page',
      });

  @override
  Future<ComicDetail> getComicDetail(String comicSlug) async {
    final json = await _getJson('/manga/detail/$comicSlug');
    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw const NotFoundError('Detail komik tidak ditemukan.');
    }
    final title = (data['title'] ?? '').toString().trim();
    if (title.isEmpty) {
      throw const ParseError('Judul komik Shinigami kosong.');
    }
    final taxonomy = data['taxonomy'];
    return ComicDetail(
      sourceId: id,
      slug: (data['manga_id'] ?? comicSlug).toString(),
      title: title,
      cover: _pickCover(data),
      description: (data['description'] ?? '').toString().trim(),
      status: _mapStatus(data['status']),
      genres: _taxonomyNames(taxonomy, 'Genre'),
      author: _firstTaxonomyName(taxonomy, 'Author'),
      artist: _firstTaxonomyName(taxonomy, 'Artist'),
      type: _firstTaxonomyName(taxonomy, 'Format'),
    );
  }

  @override
  Future<List<ComicChapter>> getChapters(String comicSlug) async {
    final chapters = <ComicChapter>[];
    final seen = <String>{};
    String? cursor;

    for (var i = 0; i < _maxChapterPages; i++) {
      final query = <String, String>{
        'sort_by': 'chapter_number',
        'sort_order': 'desc',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      };
      final json = await _getJson('/chapter/$comicSlug/list', query);
      final rawList = json['data'];
      if (rawList is! List || rawList.isEmpty) break;

      var added = 0;
      for (final entry in rawList) {
        if (entry is! Map<String, dynamic>) continue;
        final chapterId = (entry['chapter_id'] ?? '').toString().trim();
        if (chapterId.isEmpty || !seen.add(chapterId)) continue;
        final number = _toDouble(entry['chapter_number']);
        final rawTitle = (entry['chapter_title'] ?? '').toString().trim();
        final title = rawTitle.isNotEmpty
            ? rawTitle
            : (number != null ? 'Chapter ${_formatNumber(number)}' : 'Chapter');
        final rawDate = entry['release_date'];
        chapters.add(
          ComicChapter(
            slug: chapterId,
            title: title,
            number: number,
            date: rawDate is String ? DateTime.tryParse(rawDate) : null,
            language: language,
          ),
        );
        added++;
      }

      final meta = json['meta'];
      final hasNext = meta is Map && meta['has_next'] == true;
      final nextCursor =
          meta is Map ? (meta['next_cursor'] ?? '').toString() : '';
      if (!hasNext || nextCursor.isEmpty || added == 0) break;
      cursor = nextCursor;
    }

    chapters.sort(compareChapters);
    return chapters;
  }

  @override
  Future<List<ComicPage>> getChapterPages(String chapterSlug) async {
    final json = await _getJson('/chapter/detail/$chapterSlug');
    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw const NotFoundError('Halaman chapter tidak ditemukan.');
    }
    final cdnBase = (data['base_url'] ?? '').toString().trim();
    final chapter = data['chapter'];
    if (chapter is! Map<String, dynamic>) {
      throw const ParseError('Daftar gambar chapter tidak valid.');
    }
    final path = (chapter['path'] ?? '').toString().trim();
    final rawPages = chapter['data'];
    if (rawPages is! List) {
      throw const ParseError('Daftar halaman chapter kosong.');
    }

    final basePrefix = cdnBase.replaceFirst(RegExp(r'/+$'), '');
    final pathPart = path.startsWith('/') ? path : '/$path';
    final normalizedPath = pathPart.endsWith('/') ? pathPart : '$pathPart/';
    final pageHeaders = _headers;
    final pages = <ComicPage>[];

    for (var i = 0; i < rawPages.length; i++) {
      final file = rawPages[i].toString().trim();
      if (file.isEmpty) continue;
      final url = file.startsWith('http')
          ? Uri.tryParse(file)
          : Uri.tryParse('$basePrefix$normalizedPath$file');
      if (url == null || url.scheme != 'https') continue;
      pages.add(
        ComicPage(
          index: pages.length,
          url: url,
          headers: pageHeaders,
        ),
      );
    }
    return pages;
  }

  static Uri? _pickCover(Map<String, dynamic> map) {
    final portrait = (map['cover_portrait_url'] ?? '').toString().trim();
    final image = (map['cover_image_url'] ?? '').toString().trim();
    final raw = portrait.isNotEmpty ? portrait : image;
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    return uri != null && uri.scheme == 'https' ? uri : null;
  }

  static String _mapStatus(Object? raw) {
    return switch (raw) {
      1 || '1' => 'ongoing',
      2 || '2' => 'completed',
      3 || '3' => 'hiatus',
      _ => '',
    };
  }

  static List<String> _taxonomyNames(Object? taxonomy, String key) {
    if (taxonomy is! Map) return const [];
    final list = taxonomy[key];
    if (list is! List) return const [];
    return [
      for (final item in list)
        if (item is Map && (item['name'] ?? '').toString().trim().isNotEmpty)
          (item['name'] as Object).toString().trim(),
    ];
  }

  static String? _firstTaxonomyName(Object? taxonomy, String key) {
    final list = _taxonomyNames(taxonomy, key);
    return list.isEmpty ? null : list.join(', ');
  }

  static double? _toDouble(Object? raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw);
    return null;
  }

  static String _formatNumber(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';
}

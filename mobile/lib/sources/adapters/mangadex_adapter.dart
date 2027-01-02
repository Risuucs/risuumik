import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import '../../core/app_version.dart';
import '../models.dart';
import '../net/source_http.dart';
import '../source_adapter.dart';
import '../source_error.dart';

const _apiHost = 'api.mangadex.org';
const _uploadsHost = 'uploads.mangadex.org';
final _reportUrl = Uri.https('api.mangadex.network', '/report');

const _listLimit = 24;
const _feedLimit = 100;
const _maxOffsetWindow = 10000;
const _minGap = Duration(milliseconds: 200);
const _atHomeWindow = Duration(minutes: 1);
const _atHomeMaxPerWindow = 40;

const _baseHeaders = {'User-Agent': 'RisuuMik/$kAppVersion'};

class MangaDexAdapter implements ComicSourceAdapter {
  MangaDexAdapter(
    this._http, {
    DateTime Function()? now,
    Future<void> Function(Duration)? wait,
  })  : _now = now ?? DateTime.now,
        _wait = wait ?? Future<void>.delayed;

  final SourceHttp _http;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _wait;

  Future<void> _queue = Future.value();
  DateTime? _lastRequestAt;
  final _atHomeTimes = Queue<DateTime>();
  Map<String, String>? _genreTagIds;

  @override
  String get id => 'mangadex';

  @override
  String get name => 'MangaDex';

  @override
  String get language => 'id/en';

  @override
  Uri get baseUrl => Uri.https('mangadex.org', '/');

  @override
  Uri? get iconUrl => null;

  @override
  bool get supportsLatest => true;

  @override
  bool get supportsSchedule => false;

  @override
  ContentType get contentType => ContentType.comic;

  @override
  Future<ComicList> getLatestUpdates({int page = 1}) {
    return _listManga(
      page: page,
      orderKey: 'order[latestUploadedChapter]',
    );
  }

  @override
  Future<ComicList> getPopular({int page = 1}) {
    return _listManga(
      page: page,
      orderKey: 'order[followedCount]',
    );
  }

  @override
  Future<ComicList> searchComics(String query, {int page = 1}) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return Future.value(const ComicList(items: []));
    }
    return _listManga(
      page: page,
      orderKey: 'order[relevance]',
      title: trimmed,
    );
  }

  /// Pencarian / daftar MangaDex dengan filter API lengkap (`originalLanguage[]`,
  /// `status[]`, `availableTranslatedLanguage[]`, dan `includedTags[]`).
  Future<ComicList> getFilteredComics(
    ComicFilter filter, {
    String orderKey = 'order[followedCount]',
    String orderDir = 'desc',
    int page = 1,
  }) async {
    final trimmed = filter.query.trim();
    final originalLanguages = switch (filter.type?.toLowerCase()) {
      'manga' => const ['ja'],
      'manhwa' => const ['ko'],
      'manhua' => const ['zh', 'zh-hk'],
      _ => null,
    };
    final statuses = switch (filter.status?.toLowerCase()) {
      'ongoing' => const ['ongoing'],
      'completed' => const ['completed'],
      _ => null,
    };
    final translatedLanguages = switch (filter.language?.toLowerCase()) {
      'id' => const ['id'],
      'en' => const ['en'],
      _ => null,
    };

    List<String>? includedTagIds;
    if (filter.genres.isNotEmpty) {
      final tagMap = await _loadGenreTagIds();
      final ids = <String>[];
      for (final genre in filter.genres) {
        final tagId = tagMap[genre.trim().toLowerCase()];
        if (tagId != null && tagId.isNotEmpty && !ids.contains(tagId)) {
          ids.add(tagId);
        }
      }
      if (ids.isNotEmpty) includedTagIds = ids;
    }

    return _listManga(
      page: page,
      orderKey: orderKey,
      orderDir: orderDir,
      title: trimmed.isEmpty ? null : trimmed,
      originalLanguages: originalLanguages,
      statuses: statuses,
      translatedLanguages: translatedLanguages,
      includedTagIds: includedTagIds,
    );
  }

  Future<Map<String, String>> _loadGenreTagIds() async {
    final cached = _genreTagIds;
    if (cached != null) return cached;
    try {
      final json = await _getJson(Uri.https(_apiHost, '/manga/tag'));
      final data = _asList(json['data']);
      final map = <String, String>{};
      final fallback = <String, String>{};
      for (final raw in data) {
        final tag = _asMap(raw);
        final tagId = _asString(tag?['id']);
        final attrs = _asMap(tag?['attributes']);
        final group = _asString(attrs?['group']);
        final name = _asString(_asMap(attrs?['name'])?['en']) ??
            _pickLocale(_asMap(attrs?['name']));
        if (tagId == null || tagId.isEmpty || name == null || name.isEmpty) {
          continue;
        }
        final key = name.trim().toLowerCase();
        if (group == 'genre') {
          map[key] = tagId;
        } else {
          fallback.putIfAbsent(key, () => tagId);
        }
      }
      for (final entry in fallback.entries) {
        map.putIfAbsent(entry.key, () => entry.value);
      }
      _genreTagIds = map;
      return map;
    } on SourceError {
      return const {};
    }
  }

  Future<ComicList> _listManga({
    required int page,
    required String orderKey,
    String orderDir = 'desc',
    String? title,
    List<String>? originalLanguages,
    List<String>? statuses,
    List<String>? translatedLanguages,
    List<String>? includedTagIds,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final offset = (safePage - 1) * _listLimit;
    if (offset + _listLimit > _maxOffsetWindow) {
      return const ComicList(items: []);
    }

    final query = <String, dynamic>{
      'limit': '$_listLimit',
      'offset': '$offset',
      'contentRating[]': const ['safe', 'suggestive'],
      'includes[]': const ['cover_art'],
      orderKey: orderDir,
      'title': ?title,
      if (translatedLanguages != null) 'hasAvailableChapters': 'true',
      if (originalLanguages != null) 'originalLanguage[]': originalLanguages,
      if (statuses != null) 'status[]': statuses,
      if (translatedLanguages != null)
        'availableTranslatedLanguage[]': translatedLanguages,
      if (includedTagIds != null) 'includedTags[]': includedTagIds,
    };

    final json = await _getJson(Uri.https(_apiHost, '/manga', query));
    final data = _asList(json['data']);
    final items = <ComicSummary>[];
    for (final raw in data) {
      final summary = _parseSummary(raw);
      if (summary != null) items.add(summary);
    }
    final total = _asInt(json['total']) ?? 0;
    final nextOffset = offset + _listLimit;
    final hasNext =
        nextOffset < total && nextOffset + _listLimit <= _maxOffsetWindow;
    return ComicList(items: items, hasNext: hasNext);
  }

  @override
  Future<ComicDetail> getComicDetail(String comicSlug) async {
    _requireSlug(comicSlug);
    final json = await _getJson(Uri.https(_apiHost, '/manga/$comicSlug', {
      'includes[]': const ['cover_art', 'author', 'artist'],
    }));
    final data = _asMap(json['data']);
    if (data == null) throw const ParseError('Detail komik tidak ditemukan.');
    final attrs = _asMap(data['attributes']);
    if (attrs == null) throw const ParseError('Atribut komik tidak lengkap.');

    final mangaId = _asString(data['id']) ?? comicSlug;
    final title = _pickLocale(_asMap(attrs['title'])) ?? '';
    if (title.isEmpty) throw const ParseError('Judul komik kosong.');

    final tags = _asList(attrs['tags']);
    final genres = <String>[];
    for (final t in tags) {
      final tMap = _asMap(t);
      final tAttrs = _asMap(tMap?['attributes']);
      final name = _pickLocale(_asMap(tAttrs?['name']));
      if (name != null && name.isNotEmpty) genres.add(name);
    }

    return ComicDetail(
      sourceId: id,
      slug: mangaId,
      title: title,
      cover: _coverUrl(mangaId, _asList(data['relationships'])),
      description: _pickLocale(_asMap(attrs['description'])) ?? '',
      status: _asString(attrs['status']) ?? '',
      genres: genres,
      author: _people(_asList(data['relationships']), 'author'),
      artist: _people(_asList(data['relationships']), 'artist'),
      type: _comicType(_asString(attrs['originalLanguage'])),
    );
  }

  Future<ComicStats> getStats(String comicSlug) async {
    _requireSlug(comicSlug);
    final json = await _getJson(
      Uri.https(_apiHost, '/statistics/manga/$comicSlug'),
    );
    final entry = _asMap(_asMap(json['statistics'])?[comicSlug]);
    final rating = _asMap(entry?['rating']);
    final score = rating?['bayesian'] ?? rating?['average'];
    return ComicStats(
      rating: score is num && score > 0 ? score.toDouble() : null,
      followers: _asInt(entry?['follows']),
    );
  }

  String? _people(List<dynamic> relationships, String type) {
    final names = <String>{};
    for (final rel in relationships) {
      final relMap = _asMap(rel);
      if (_asString(relMap?['type']) != type) continue;
      final name = _asString(_asMap(relMap?['attributes'])?['name']);
      if (name != null && name.trim().isNotEmpty) names.add(name.trim());
    }
    return names.isEmpty ? null : names.join(', ');
  }

  String? _comicType(String? language) => switch (language) {
        'ja' => 'Manga',
        'ko' => 'Manhwa',
        'zh' || 'zh-hk' => 'Manhua',
        _ => null,
      };

  @override
  Future<List<ComicChapter>> getChapters(String comicSlug) async {
    _requireSlug(comicSlug);
    final chapters = <ComicChapter>[];
    var offset = 0;

    while (offset < _maxOffsetWindow) {
      final remaining = _maxOffsetWindow - offset;
      final limit = remaining < _feedLimit ? remaining : _feedLimit;
      if (limit <= 0) break;

      final json =
          await _getJson(Uri.https(_apiHost, '/manga/$comicSlug/feed', {
        'limit': '$limit',
        'offset': '$offset',
        'translatedLanguage[]': const ['id', 'en'],
        'includes[]': const ['scanlation_group'],
        'order[chapter]': 'desc',
        'order[publishAt]': 'desc',
      }));

      final data = _asList(json['data']);
      for (final raw in data) {
        final chapter = _parseChapter(raw);
        if (chapter != null) chapters.add(chapter);
      }

      final total = _asInt(json['total']) ?? 0;
      offset += limit;
      if (data.isEmpty || offset >= total) break;
    }

    chapters.sort(compareChapters);
    return chapters;
  }

  @override
  Future<List<ComicPage>> getChapterPages(
    String chapterSlug, {
    bool saver = false,
  }) async {
    _requireSlug(chapterSlug);
    final chapterJson =
        await _getJson(Uri.https(_apiHost, '/chapter/$chapterSlug'));
    final chapterData = _asMap(chapterJson['data']);
    final attrs = _asMap(chapterData?['attributes']);
    final externalUrl = _asString(attrs?['externalUrl']);
    final pageCount = _asInt(attrs?['pages']) ?? 0;
    if (externalUrl != null && externalUrl.isNotEmpty && pageCount == 0) {
      throw const UnsupportedSourceError(
        'Chapter ini hanya tersedia di situs resmi penerbit.',
      );
    }

    final atHome = await _getJson(
      Uri.https(_apiHost, '/at-home/server/$chapterSlug'),
      isAtHome: true,
    );
    final serverBase = _asString(atHome['baseUrl']);
    final chapter = _asMap(atHome['chapter']);
    final hash = _asString(chapter?['hash']);
    final files = _asList(chapter?[saver ? 'dataSaver' : 'data']);

    if (serverBase == null || hash == null || hash.isEmpty) {
      throw const ParseError('Data halaman MangaDex tidak lengkap.');
    }
    final baseUri = Uri.tryParse(serverBase);
    if (baseUri == null || baseUri.scheme != 'https' || baseUri.host.isEmpty) {
      throw const ParseError('Server gambar MangaDex tidak sah.');
    }

    final pages = <ComicPage>[];
    for (var i = 0; i < files.length; i++) {
      final file = _asString(files[i]);
      if (file == null || file.isEmpty) continue;
      final pageUrl = baseUri.replace(
        pathSegments: [
          ...baseUri.pathSegments.where((s) => s.isNotEmpty),
          saver ? 'data-saver' : 'data',
          hash,
          file,
        ],
      );
      pages.add(ComicPage(index: pages.length, url: pageUrl));
    }
    if (pages.isEmpty) {
      throw const ParseError('Chapter ini tidak memiliki halaman.');
    }
    return pages;
  }

  /// Melaporkan performa node MangaDex@Home (hanya untuk host di luar mangadex.org).
  /// Kegagalan laporan diabaikan.
  Future<void> reportImage(
    Uri url, {
    required bool success,
    required int bytes,
    required Duration duration,
  }) async {
    final host = url.host.toLowerCase();
    if (host.isEmpty || host == 'mangadex.org' || host.endsWith('.mangadex.org')) {
      return;
    }
    try {
      await _http.postJson(
        _reportUrl,
        {
          'url': url.toString(),
          'success': success,
          'bytes': bytes,
          'duration': duration.inMilliseconds,
          'cached': false,
        },
        headers: _baseHeaders,
      );
    } on SourceError {
      // Kegagalan laporan diabaikan sesuai dokumentasi MangaDex.
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri url, {bool isAtHome = false}) {
    return _enqueue(() async {
      await _throttle(isAtHome: isAtHome);
      final response = await _http.get(url, headers: _baseHeaders);
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } on FormatException {
        throw const ParseError('Respons MangaDex bukan JSON yang sah.');
      }
      throw const ParseError('Format respons MangaDex tidak dikenali.');
    });
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<void> _throttle({required bool isAtHome}) async {
    if (isAtHome) {
      final now = _now();
      while (_atHomeTimes.isNotEmpty &&
          now.difference(_atHomeTimes.first) >= _atHomeWindow) {
        _atHomeTimes.removeFirst();
      }
      if (_atHomeTimes.length >= _atHomeMaxPerWindow) {
        final waitFor = _atHomeWindow - now.difference(_atHomeTimes.first);
        if (waitFor > Duration.zero) await _wait(waitFor);
        final after = _now();
        while (_atHomeTimes.isNotEmpty &&
            after.difference(_atHomeTimes.first) >= _atHomeWindow) {
          _atHomeTimes.removeFirst();
        }
      }
    }

    final last = _lastRequestAt;
    if (last != null) {
      final elapsed = _now().difference(last);
      if (elapsed < _minGap) {
        await _wait(_minGap - elapsed);
      }
    }

    final stamp = _now();
    _lastRequestAt = stamp;
    if (isAtHome) _atHomeTimes.addLast(stamp);
  }

  ComicSummary? _parseSummary(dynamic raw) {
    final map = _asMap(raw);
    final attrs = _asMap(map?['attributes']);
    final mangaId = _asString(map?['id']);
    final title = _pickLocale(_asMap(attrs?['title']));
    if (mangaId == null || mangaId.isEmpty || title == null || title.isEmpty) {
      return null;
    }
    final genres = <String>[];
    for (final t in _asList(attrs?['tags'])) {
      final tAttrs = _asMap(_asMap(t)?['attributes']);
      final name = _asString(_asMap(tAttrs?['name'])?['en']) ??
          _pickLocale(_asMap(tAttrs?['name']));
      if (name != null && name.isNotEmpty) genres.add(name);
    }
    final languages = <String>[];
    for (final lang in _asList(attrs?['availableTranslatedLanguages'])) {
      final s = _asString(lang);
      if (s != null && s.isNotEmpty) languages.add(s.toLowerCase());
    }
    return ComicSummary(
      sourceId: id,
      slug: mangaId,
      title: title,
      cover: _coverUrl(mangaId, _asList(map?['relationships'])),
      latestChapter: _asString(attrs?['lastChapter']),
      type: _comicType(_asString(attrs?['originalLanguage'])),
      status: _asString(attrs?['status']),
      genres: genres,
      languages: languages,
    );
  }

  ComicChapter? _parseChapter(dynamic raw) {
    final map = _asMap(raw);
    final attrs = _asMap(map?['attributes']);
    final chapterId = _asString(map?['id']);
    if (chapterId == null || chapterId.isEmpty || attrs == null) return null;

    final numRaw = _asString(attrs['chapter']);
    final number = numRaw == null ? null : double.tryParse(numRaw.trim());
    final rawTitle = _asString(attrs['title'])?.trim();
    final title = (rawTitle != null && rawTitle.isNotEmpty)
        ? rawTitle
        : (numRaw != null && numRaw.trim().isNotEmpty
            ? 'Chapter ${numRaw.trim()}'
            : 'Chapter');

    final publishRaw = _asString(attrs['publishAt']) ??
        _asString(attrs['readableAt']) ??
        _asString(attrs['createdAt']);
    final date = publishRaw == null ? null : DateTime.tryParse(publishRaw);

    String? group;
    for (final rel in _asList(map?['relationships'])) {
      final relMap = _asMap(rel);
      if (_asString(relMap?['type']) == 'scanlation_group') {
        final name = _asString(_asMap(relMap?['attributes'])?['name']);
        if (name != null && name.isNotEmpty) {
          group = name;
          break;
        }
      }
    }

    return ComicChapter(
      slug: chapterId,
      title: title,
      number: number,
      date: date,
      language: _asString(attrs['translatedLanguage']),
      scanlationGroup: group,
    );
  }

  Uri? _coverUrl(String mangaId, List<dynamic> relationships) {
    for (final rel in relationships) {
      final relMap = _asMap(rel);
      if (_asString(relMap?['type']) != 'cover_art') continue;
      final fileName = _asString(_asMap(relMap?['attributes'])?['fileName']);
      if (fileName != null && fileName.isNotEmpty) {
        return Uri.https(
          _uploadsHost,
          '/covers/$mangaId/$fileName.256.jpg',
        );
      }
    }
    return null;
  }

  String? _pickLocale(Map<String, dynamic>? map) {
    if (map == null || map.isEmpty) return null;
    for (final lang in const ['id', 'en']) {
      final v = _asString(map[lang]);
      if (v != null && v.trim().isNotEmpty) return v.trim();
    }
    for (final v in map.values) {
      final s = _asString(v);
      if (s != null && s.trim().isNotEmpty) return s.trim();
    }
    return null;
  }

  void _requireSlug(String slug) {
    if (slug.isEmpty ||
        slug.contains('/') ||
        slug.contains('..') ||
        slug.contains('?')) {
      throw const ParseError('ID komik/chapter MangaDex tidak sah.');
    }
  }
}

Map<String, dynamic>? _asMap(dynamic v) =>
    v is Map<String, dynamic> ? v : (v is Map ? Map<String, dynamic>.from(v) : null);

List<dynamic> _asList(dynamic v) => v is List ? v : const [];

String? _asString(dynamic v) => v is String ? v : null;

int? _asInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : null);

import 'package:html/parser.dart' as html_parser;

import '../config/source_config.dart';
import '../models.dart';
import '../net/source_http.dart';
import '../source_adapter.dart';
import '../source_error.dart';
import 'value_picker.dart';

const _maxChapterPages = 50;
const _emptyBodyThreshold = 500;

class ConfigurableHtmlAdapter implements ComicSourceAdapter {
  ConfigurableHtmlAdapter(
    this.config,
    this._http, {
    this._regexRunner,
  });

  final SourceConfig config;
  final SourceHttp _http;
  final RegexRunner? _regexRunner;

  /// Runner regex yang dipakai saat parsing HTML (opsional untuk subclass/test).
  RegexRunner? get regexRunner => _regexRunner;
  int _mirrorIndex = 0;

  @override
  String get id => config.id;

  @override
  String get name => config.name;

  @override
  String get language => config.language;

  @override
  Uri get baseUrl => config.mirrors[_mirrorIndex];

  @override
  Uri? get iconUrl => null;

  /// Header untuk memuat sampul (Referer dan header dari config).
  Map<String, String> get imageHeaders => _headersFor(baseUrl);

  @override
  bool get supportsLatest => config.latest != null;

  @override
  bool get supportsSchedule => false;

  @override
  ContentType get contentType => ContentType.comic;

  @override
  Future<ComicList> getLatestUpdates({int page = 1}) {
    final rules = config.latest;
    if (rules == null) {
      throw const UnsupportedSourceError('Sumber ini tidak mendukung terbaru.');
    }
    return _fetchList(rules, page: page);
  }

  @override
  Future<ComicList> getPopular({int page = 1}) {
    final rules = config.popular;
    if (rules == null) {
      throw const UnsupportedSourceError('Sumber ini tidak mendukung populer.');
    }
    return _fetchList(rules, page: page);
  }

  @override
  Future<ComicList> searchComics(String query, {int page = 1}) {
    final rules = config.search;
    if (rules == null) {
      throw const UnsupportedSourceError('Sumber ini tidak mendukung pencarian.');
    }
    final trimmed = query.trim();
    if (trimmed.isEmpty) return Future.value(const ComicList(items: []));
    return _fetchList(rules, page: page, query: trimmed);
  }

  Future<ComicList> _fetchList(
    ListRules rules, {
    required int page,
    String? query,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final path = rules.path
        .replaceAll('{page}', '$safePage')
        .replaceAll('{query}', query == null ? '' : Uri.encodeQueryComponent(query));
    final response = await _getWithMirrors(path);
    final doc = html_parser.parse(response.body);
    final nodes = doc.querySelectorAll(rules.item);
    if (nodes.isEmpty && response.body.trim().length > _emptyBodyThreshold) {
      throw const ParseError('Struktur halaman daftar tidak sesuai config.');
    }

    final items = <ComicSummary>[];
    for (final node in nodes) {
      final title = await pickValue(node, rules.title, runner: _regexRunner);
      final rawSlug = await pickValue(node, rules.slug, runner: _regexRunner);
      final slug = rawSlug == null ? null : normalizeSlug(rawSlug);
      if (title == null || slug == null) continue;

      Uri? cover;
      if (rules.cover != null) {
        final rawCover =
            await pickValue(node, rules.cover!, runner: _regexRunner);
        cover = _resolveHttpsUrl(rawCover, response.url);
      }
      final latestChapter = rules.latestChapter == null
          ? null
          : await pickValue(node, rules.latestChapter!, runner: _regexRunner);

      items.add(ComicSummary(
        sourceId: id,
        slug: slug,
        title: title,
        cover: cover,
        latestChapter: latestChapter,
      ));
    }

    final hasNext =
        rules.hasNext != null && doc.querySelector(rules.hasNext!) != null;
    return ComicList(items: items, hasNext: hasNext);
  }

  @override
  Future<ComicDetail> getComicDetail(String comicSlug) async {
    final rules = config.detail;
    if (rules == null) {
      throw const UnsupportedSourceError('Sumber ini tidak mendukung detail.');
    }
    final slug = normalizeSlug(comicSlug);
    if (slug == null) throw const ParseError('Slug komik tidak sah.');
    final path = rules.path.replaceAll('{slug}', slug);
    final response = await _getWithMirrors(path);
    final doc = html_parser.parse(response.body);
    final root = doc.documentElement;
    if (root == null) throw const ParseError('Halaman detail kosong.');

    final title = await pickValue(root, rules.title, runner: _regexRunner);
    if (title == null) throw const ParseError('Judul komik tidak ditemukan.');

    final rawCover = rules.cover == null
        ? null
        : await pickValue(root, rules.cover!, runner: _regexRunner);
    final description = rules.description == null
        ? ''
        : (await pickValue(root, rules.description!, runner: _regexRunner) ?? '');
    final status = rules.status == null
        ? ''
        : (await pickValue(root, rules.status!, runner: _regexRunner) ?? '');
    final genres = rules.genres == null
        ? const <String>[]
        : await pickValues(root, rules.genres!, runner: _regexRunner);

    return ComicDetail(
      sourceId: id,
      slug: slug,
      title: title,
      cover: _resolveHttpsUrl(rawCover, response.url),
      description: description,
      status: status,
      genres: genres,
    );
  }

  @override
  Future<List<ComicChapter>> getChapters(String comicSlug) async {
    final rules = config.chapters;
    if (rules == null) {
      throw const UnsupportedSourceError('Sumber ini tidak mendukung chapter.');
    }
    final slug = normalizeSlug(comicSlug);
    if (slug == null) throw const ParseError('Slug komik tidak sah.');

    final paged = rules.path.contains('{page}');
    final chapters = <ComicChapter>[];
    final seen = <String>{};

    for (var page = 1; page <= _maxChapterPages; page++) {
      final path = rules.path
          .replaceAll('{slug}', slug)
          .replaceAll('{page}', '$page');
      final response = await _getWithMirrors(path);
      final doc = html_parser.parse(response.body);
      final nodes = doc.querySelectorAll(rules.item);
      if (nodes.isEmpty) break;

      var added = 0;
      for (final node in nodes) {
        final rawSlug = await pickValue(node, rules.slug, runner: _regexRunner);
        final chSlug = rawSlug == null ? null : normalizeSlug(rawSlug);
        final title = await pickValue(node, rules.title, runner: _regexRunner);
        if (chSlug == null || title == null || !seen.add(chSlug)) continue;

        final numRaw = rules.number == null
            ? null
            : await pickValue(node, rules.number!, runner: _regexRunner);
        final number = _parseChapterNumber(numRaw);

        final dateRaw = rules.date == null
            ? null
            : await pickValue(node, rules.date!, runner: _regexRunner);
        final date = dateRaw == null ? null : DateTime.tryParse(dateRaw);

        chapters.add(ComicChapter(
          slug: chSlug,
          title: title,
          number: number,
          date: date,
        ));
        added++;
      }

      final hasNext =
          rules.hasNext != null && doc.querySelector(rules.hasNext!) != null;
      if (!paged || !hasNext || added == 0) break;
    }

    chapters.sort(compareChapters);
    return chapters;
  }

  @override
  Future<List<ComicPage>> getChapterPages(String chapterSlug) async {
    final rules = config.pages;
    if (rules == null) {
      throw const UnsupportedSourceError('Sumber ini tidak mendukung halaman.');
    }
    final slug = normalizeSlug(chapterSlug);
    if (slug == null) throw const ParseError('Slug chapter tidak sah.');
    final path = rules.path.replaceAll('{slug}', slug);
    final response = await _getWithMirrors(path);
    final doc = html_parser.parse(response.body);
    final nodes = doc.querySelectorAll(rules.item);
    final activeMirror = config.mirrors[_mirrorIndex];
    final headers = _headersFor(activeMirror);

    final pages = <ComicPage>[];
    for (final node in nodes) {
      String? rawUrl;
      for (final attr in rules.attrs) {
        final candidate = node.attributes[attr]?.trim();
        if (candidate != null && candidate.isNotEmpty) {
          rawUrl = candidate;
          break;
        }
      }
      final url = _resolveHttpsUrl(rawUrl, response.url);
      if (url == null) continue;
      pages.add(ComicPage(index: pages.length, url: url, headers: headers));
    }
    if (pages.isEmpty) {
      throw const ParseError('Halaman chapter tidak ditemukan.');
    }
    return pages;
  }

  Future<SourceResponse> _getWithMirrors(String path) async {
    final count = config.mirrors.length;
    SourceError? lastError;
    for (var offset = 0; offset < count; offset++) {
      final index = (_mirrorIndex + offset) % count;
      final mirror = config.mirrors[index];
      final target = mirror.resolve(path);
      try {
        final response = await _http.get(target, headers: _headersFor(mirror));
        _mirrorIndex = index;
        return response;
      } on ChallengeError {
        rethrow;
      } on NetworkError catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? const NetworkError();
  }

  Map<String, String> _headersFor(Uri mirror) {
    final origin = mirror.toString().replaceAll(RegExp(r'/$'), '');
    final result = <String, String>{
      for (final e in config.headers.entries)
        e.key: e.value.replaceAll('{mirror}', origin),
    };
    result.putIfAbsent('Referer', () => '$origin/');
    return Map.unmodifiable(result);
  }

  Uri? _resolveHttpsUrl(String? raw, Uri base) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = Uri.tryParse(raw.trim());
    if (parsed == null) return null;
    final resolved = base.resolveUri(parsed);
    if (resolved.scheme != 'https' || resolved.host.isEmpty) return null;
    return resolved;
  }

  double? _parseChapterNumber(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }
}

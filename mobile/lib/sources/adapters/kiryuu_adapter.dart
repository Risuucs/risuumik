import 'package:html/parser.dart' as html_parser;

import '../config/source_config.dart';
import '../models.dart';
import '../net/source_http.dart';
import '../source_error.dart';
import 'configurable_html_adapter.dart';
import 'value_picker.dart';

/// Portal resmi info domain aktif Kiryuu.
const kKiryuuPortalUrl = 'https://kiryuu.io/domain/';

/// Konfigurasi bawaan Kiryuu (skema v1), sesuai `extensions/kiryuu.json`.
/// Selektor diverifikasi dari DOM langsung `https://v8.kiryuu.to/`.
const kKiryuuConfigJson = r'''
{
  "schema": 1,
  "id": "kiryuu",
  "name": "Kiryuu",
  "language": "id",
  "version": 1,
  "mirrors": [
    "https://v8.kiryuu.to"
  ],
  "headers": {
    "Referer": "{mirror}/",
    "Accept-Language": "id-ID,id;q=0.9,en;q=0.8"
  },
  "latest": {
    "path": "/manga/page/{page}/?order=update",
    "item": "#search-results > div",
    "title": { "selector": "h1" },
    "slug": { "selector": "a", "attr": "href", "regex": "/manga/([^/]+)/?$" },
    "cover": { "selector": "img.wp-post-image", "attr": "data-src", "attrFallback": "src" },
    "latestChapter": { "selector": "a.link-self p" },
    "hasNext": "link[rel='next']"
  },
  "popular": {
    "path": "/wp-admin/admin-ajax.php?action=advanced_search&page={page}&orderby=popular&order=desc",
    "item": "body > div",
    "title": { "selector": "a.line-clamp-1" },
    "slug": { "selector": "a", "attr": "href", "regex": "/manga/([^/]+)/?$" },
    "cover": { "selector": "img.wp-post-image", "attr": "data-src", "attrFallback": "src" },
    "latestChapter": { "selector": "span.text-gray-300" }
  },
  "search": {
    "path": "/wp-admin/admin-ajax.php?action=advanced_search&query={query}&page={page}&orderby=popular&order=desc",
    "item": "body > div",
    "title": { "selector": "a.line-clamp-1" },
    "slug": { "selector": "a", "attr": "href", "regex": "/manga/([^/]+)/?$" },
    "cover": { "selector": "img.wp-post-image", "attr": "data-src", "attrFallback": "src" },
    "latestChapter": { "selector": "span.text-gray-300" }
  },
  "detail": {
    "path": "/manga/{slug}/",
    "title": { "selector": "h1[itemprop='name']" },
    "cover": { "selector": "div[itemprop='image'] img", "attr": "data-src", "attrFallback": "src" },
    "description": { "selector": "div[itemprop='description'][data-show='false']" },
    "status": {
      "selector": "body script[type='application/ld+json']",
      "regex": "\"creativeWorkStatus\"\\s*:\\s*\"([^\"]+)\""
    },
    "genres": { "selector": "a[itemprop='genre'] span" }
  },
  "chapters": {
    "path": "/manga/{slug}/",
    "item": "#chapter-list > div[data-chapter-number]",
    "slug": { "selector": "a", "attr": "href", "regex": "/manga/(.+?)/?$" },
    "title": { "selector": "a .font-medium span" },
    "number": { "attr": "data-chapter-number" },
    "date": { "selector": "time", "attr": "datetime" }
  },
  "pages": {
    "path": "/manga/{slug}/",
    "item": "section[data-image-data] img",
    "attrs": ["data-src", "data-lazy-src", "src"]
  }
}
''';

const _searchAjaxPath = '/wp-admin/admin-ajax.php?action=advanced_search';

/// Adapter Kiryuu berbasis `ConfigurableHtmlAdapter`.
/// Pencarian menggunakan POST form ke endpoint `advanced_search` karena
/// `v8.kiryuu.to` tidak merender hasil pencarian pada respons GET awal.
class KiryuuAdapter extends ConfigurableHtmlAdapter {
  KiryuuAdapter(
    SourceConfig config,
    this._http, {
    RegexRunner? regexRunner,
  })  : _regexRunner = regexRunner,
        super(config, _http, regexRunner: regexRunner);

  final SourceHttp _http;
  final RegexRunner? _regexRunner;

  @override
  Future<ComicList> searchComics(String query, {int page = 1}) async {
    final rules = config.search;
    if (rules == null) {
      throw const UnsupportedSourceError('Sumber ini tidak mendukung pencarian.');
    }
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const ComicList(items: []);
    final safePage = page < 1 ? 1 : page;
    final target = baseUrl.resolve(_searchAjaxPath);
    final response = await _http.postForm(
      target,
      {
        'query': trimmed,
        'page': '$safePage',
        'orderby': 'popular',
        'order': 'desc',
      },
      headers: imageHeaders,
    );
    final doc = html_parser.parse(response.body);
    final nodes = doc.querySelectorAll(rules.item);
    if (nodes.isEmpty && response.body.trim().length > 500) {
      throw const ParseError('Struktur halaman pencarian tidak sesuai config.');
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

  Uri? _resolveHttpsUrl(String? raw, Uri base) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = Uri.tryParse(raw.trim());
    if (parsed == null) return null;
    final resolved = base.resolveUri(parsed);
    if (resolved.scheme != 'https' || resolved.host.isEmpty) return null;
    return resolved;
  }
}

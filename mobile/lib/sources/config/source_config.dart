import 'dart:convert';
import 'dart:io';

import 'package:html/parser.dart' as html_parser;

const kMaxConfigBytes = 64 * 1024;
const _maxSelector = 200;
const _maxRegex = 200;
const _maxMirrors = 5;
const _allowedHeaders = {'Referer', 'Accept-Language'};

class ConfigError implements Exception {
  const ConfigError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Cara mengambil satu nilai dari sebuah elemen.
class ValueSpec {
  const ValueSpec({
    this.selector,
    this.attr = 'text',
    this.regex,
    this.attrFallback,
  });

  /// null = elemen itu sendiri.
  final String? selector;

  /// `text` atau nama atribut.
  final String attr;
  final String? regex;
  final String? attrFallback;
}

class ListRules {
  const ListRules({
    required this.path,
    required this.item,
    required this.title,
    required this.slug,
    this.cover,
    this.latestChapter,
    this.hasNext,
  });

  final String path;
  final String item;
  final ValueSpec title;
  final ValueSpec slug;
  final ValueSpec? cover;
  final ValueSpec? latestChapter;
  final String? hasNext;
}

class DetailRules {
  const DetailRules({
    required this.path,
    required this.title,
    this.cover,
    this.description,
    this.status,
    this.genres,
  });

  final String path;
  final ValueSpec title;
  final ValueSpec? cover;
  final ValueSpec? description;
  final ValueSpec? status;
  final ValueSpec? genres;
}

class ChapterRules {
  const ChapterRules({
    required this.path,
    required this.item,
    required this.slug,
    required this.title,
    this.number,
    this.date,
    this.hasNext,
  });

  final String path;
  final String item;
  final ValueSpec slug;
  final ValueSpec title;
  final ValueSpec? number;
  final ValueSpec? date;
  final String? hasNext;
}

class PageRules {
  const PageRules({
    required this.path,
    required this.item,
    required this.attrs,
  });

  final String path;
  final String item;

  /// Atribut berurutan; yang pertama terisi dipakai.
  final List<String> attrs;
}

/// Aturan sumber dari JSON. Hanya data; tidak ada kode yang dijalankan.
class SourceConfig {
  SourceConfig._({
    required this.id,
    required this.name,
    required this.language,
    required this.version,
    required this.mirrors,
    required this.headers,
    required this.latest,
    required this.popular,
    required this.search,
    required this.detail,
    required this.chapters,
    required this.pages,
    required this.raw,
  });

  factory SourceConfig.parse(String json) {
    if (utf8.encode(json).length > kMaxConfigBytes) {
      throw const ConfigError('Berkas config lebih dari 64 KB.');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw const ConfigError('Berkas bukan JSON yang sah.');
    }
    final map = _object(decoded, 'config');
    if (map['schema'] != 1) {
      throw const ConfigError('Versi skema tidak didukung.');
    }
    final id = _string(map, 'id', 32);
    if (!RegExp(r'^[a-z0-9-]{2,32}$').hasMatch(id)) {
      throw const ConfigError('id hanya huruf kecil, angka, dan "-" (2-32).');
    }
    final language = _string(map, 'language', 8);
    if (!RegExp(r'^[a-z]{2,3}(-[A-Za-z]{2,4})?$').hasMatch(language)) {
      throw const ConfigError('language harus kode bahasa, contoh "id".');
    }
    final version = map['version'];
    if (version is! int || version < 1) {
      throw const ConfigError('version harus bilangan bulat mulai 1.');
    }
    return SourceConfig._(
      id: id,
      name: _string(map, 'name', 60),
      language: language,
      version: version,
      mirrors: _mirrors(map['mirrors']),
      headers: _headers(map['headers']),
      latest: _list(map, 'latest'),
      popular: _list(map, 'popular'),
      search: _list(map, 'search', require: '{query}'),
      detail: _detail(map),
      chapters: _chapters(map),
      pages: _pages(map),
      raw: map,
    );
  }

  final String id;
  final String name;
  final String language;
  final int version;

  /// Urutan = prioritas.
  final List<Uri> mirrors;
  final Map<String, String> headers;
  final ListRules? latest;
  final ListRules? popular;
  final ListRules? search;
  final DetailRules? detail;
  final ChapterRules? chapters;
  final PageRules? pages;
  /// JSON asli, dipakai untuk menyimpan ulang.
  final Map<String, dynamic> raw;

  String toJson() => jsonEncode(raw);
}

Map<String, dynamic> _object(Object? value, String name) {
  if (value is Map<String, dynamic>) return value;
  throw ConfigError('$name harus berupa objek.');
}

String _string(Map<String, dynamic> map, String key, int max) {
  final value = map[key];
  if (value is! String || value.trim().isEmpty || value.length > max) {
    throw ConfigError('$key wajib diisi (maks $max karakter).');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> map, String key, int max) {
  return map[key] == null ? null : _string(map, key, max);
}

List<Uri> _mirrors(Object? value) {
  if (value is! List || value.isEmpty || value.length > _maxMirrors) {
    throw const ConfigError('mirrors harus berisi 1 sampai 5 alamat.');
  }
  return List.unmodifiable(value.map(_mirror));
}

Uri _mirror(Object? value) {
  final uri = value is String ? Uri.tryParse(value) : null;
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      !_publicName(uri.host)) {
    throw ConfigError('Alamat mirror tidak diizinkan: $value');
  }
  return Uri(
    scheme: 'https',
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
  );
}

/// Nama host publik: bukan IP literal dan bukan nama internal.
bool _publicName(String host) {
  final name = host.toLowerCase();
  if (InternetAddress.tryParse(name) != null) return false;
  // Label terakhir harus diawali huruf: menolak "127.1", "0x7f.0.0.1", dan
  // nama tanpa titik seperti "localhost".
  if (!RegExp(r'^([a-z0-9_-]+\.)+[a-z][a-z0-9-]*$').hasMatch(name)) {
    return false;
  }
  return !(name.endsWith('.localhost') ||
      name.endsWith('.local') ||
      name.endsWith('.internal'));
}

Map<String, String> _headers(Object? value) {
  if (value == null) return const {};
  final map = _object(value, 'headers');
  final result = <String, String>{};
  for (final entry in map.entries) {
    final text = entry.value;
    if (!_allowedHeaders.contains(entry.key) ||
        text is! String ||
        text.length > 200 ||
        text.contains(RegExp(r'[\r\n]'))) {
      throw ConfigError('Header tidak diizinkan: ${entry.key}');
    }
    result[entry.key] = text;
  }
  return Map.unmodifiable(result);
}

String _path(Map<String, dynamic> map, String? require) {
  final path = _string(map, 'path', 500);
  if (!path.startsWith('/') || path.startsWith('//') || path.contains(r'\')) {
    throw ConfigError('path harus relatif dan diawali satu "/": $path');
  }
  if (require != null && !path.contains(require)) {
    throw ConfigError('path wajib memuat $require: $path');
  }
  return path;
}

String _selector(Map<String, dynamic> map, String key) {
  final sel = _string(map, key, _maxSelector);
  _validateSelector(sel, key);
  return sel;
}

String? _optionalSelector(Map<String, dynamic> map, String key) {
  final sel = _optionalString(map, key, _maxSelector);
  if (sel != null) _validateSelector(sel, key);
  return sel;
}

void _validateSelector(String selector, String field) {
  final probe = html_parser.parseFragment('<div></div>');
  try {
    probe.querySelector(selector);
  } on UnimplementedError {
    throw ConfigError('Selektor tidak didukung pada $field: $selector');
  } on UnsupportedError {
    throw ConfigError('Selektor tidak didukung pada $field: $selector');
  } on FormatException {
    throw ConfigError('Selektor tidak sah pada $field: $selector');
  }
}

ValueSpec _value(Map<String, dynamic> map, String key) {
  final spec = _object(map[key], key);
  final regex = _optionalString(spec, 'regex', _maxRegex);
  if (regex != null) {
    try {
      RegExp(regex);
    } on FormatException {
      throw ConfigError('regex tidak sah pada $key.');
    }
  }
  return ValueSpec(
    selector: _optionalSelector(spec, 'selector'),
    attr: _optionalString(spec, 'attr', 60) ?? 'text',
    regex: regex,
    attrFallback: _optionalString(spec, 'attrFallback', 60),
  );
}

ValueSpec? _optionalValue(Map<String, dynamic> map, String key) {
  return map[key] == null ? null : _value(map, key);
}

ListRules? _list(Map<String, dynamic> root, String key, {String? require}) {
  if (root[key] == null) return null;
  final map = _object(root[key], key);
  return ListRules(
    path: _path(map, require),
    item: _selector(map, 'item'),
    title: _value(map, 'title'),
    slug: _value(map, 'slug'),
    cover: _optionalValue(map, 'cover'),
    latestChapter: _optionalValue(map, 'latestChapter'),
    hasNext: _optionalSelector(map, 'hasNext'),
  );
}

DetailRules? _detail(Map<String, dynamic> root) {
  if (root['detail'] == null) return null;
  final map = _object(root['detail'], 'detail');
  return DetailRules(
    path: _path(map, '{slug}'),
    title: _value(map, 'title'),
    cover: _optionalValue(map, 'cover'),
    description: _optionalValue(map, 'description'),
    status: _optionalValue(map, 'status'),
    genres: _optionalValue(map, 'genres'),
  );
}

ChapterRules? _chapters(Map<String, dynamic> root) {
  if (root['chapters'] == null) return null;
  final map = _object(root['chapters'], 'chapters');
  return ChapterRules(
    path: _path(map, '{slug}'),
    item: _selector(map, 'item'),
    slug: _value(map, 'slug'),
    title: _value(map, 'title'),
    number: _optionalValue(map, 'number'),
    date: _optionalValue(map, 'date'),
    hasNext: _optionalSelector(map, 'hasNext'),
  );
}

PageRules? _pages(Map<String, dynamic> root) {
  if (root['pages'] == null) return null;
  final map = _object(root['pages'], 'pages');
  final attrs = map['attrs'];
  if (attrs is! List ||
      attrs.isEmpty ||
      attrs.length > 5 ||
      attrs.any((a) => a is! String || a.isEmpty || a.length > 60)) {
    throw const ConfigError('pages.attrs harus berisi 1 sampai 5 atribut.');
  }
  return PageRules(
    path: _path(map, '{slug}'),
    item: _selector(map, 'item'),
    attrs: List.unmodifiable(attrs.cast<String>()),
  );
}

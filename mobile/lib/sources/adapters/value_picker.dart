import 'dart:async';
import 'dart:isolate';

import 'package:html/dom.dart';

import '../config/source_config.dart';

const _maxRegexInput = 2000;
const _regexTimeout = Duration(seconds: 1);

/// Menjalankan regex pada satu teks; mengembalikan grup 1 bila ada, atau grup 0.
typedef RegexRunner = Future<String?> Function(String pattern, String input);

Future<String?> runRegexInIsolate(String pattern, String input) async {
  final limited =
      input.length > _maxRegexInput ? input.substring(0, _maxRegexInput) : input;
  final port = ReceivePort();
  Isolate? isolate;
  try {
    isolate = await Isolate.spawn(_regexEntry, [port.sendPort, pattern, limited]);
    final result = await port.first.timeout(_regexTimeout);
    return result is String ? result : null;
  } on TimeoutException {
    isolate?.kill(priority: Isolate.immediate);
    return null;
  } on Object {
    return null;
  } finally {
    port.close();
  }
}

void _regexEntry(List<dynamic> args) {
  final send = args[0] as SendPort;
  final pattern = args[1] as String;
  final input = args[2] as String;
  try {
    final match = RegExp(pattern).firstMatch(input);
    if (match == null) {
      send.send(null);
      return;
    }
    final group = match.groupCount >= 1 ? match.group(1) : match.group(0);
    send.send(group);
  } on FormatException {
    send.send(null);
  }
}

Future<String?> pickValue(
  Element root,
  ValueSpec spec, {
  RegexRunner? runner,
}) async {
  final target = spec.selector == null ? root : root.querySelector(spec.selector!);
  if (target == null) return null;
  final raw = _extract(target, spec);
  if (raw == null || raw.isEmpty) return null;
  final pattern = spec.regex;
  if (pattern == null) return raw;
  final run = runner ?? runRegexInIsolate;
  final matched = await run(pattern, raw);
  final trimmed = matched?.trim();
  return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
}

Future<List<String>> pickValues(
  Element root,
  ValueSpec spec, {
  RegexRunner? runner,
}) async {
  final targets =
      spec.selector == null ? [root] : root.querySelectorAll(spec.selector!);
  final results = <String>[];
  final run = runner ?? runRegexInIsolate;
  for (final target in targets) {
    final raw = _extract(target, spec);
    if (raw == null || raw.isEmpty) continue;
    final value = spec.regex == null ? raw : await run(spec.regex!, raw);
    final trimmed = value?.trim();
    if (trimmed != null && trimmed.isNotEmpty) results.add(trimmed);
  }
  return results;
}

String? _extract(Element el, ValueSpec spec) {
  final first = _readAttr(el, spec.attr);
  if (first != null && first.isNotEmpty) return first;
  final fallback = spec.attrFallback;
  if (fallback != null) {
    final second = _readAttr(el, fallback);
    if (second != null && second.isNotEmpty) return second;
  }
  return null;
}

String? _readAttr(Element el, String attr) {
  final value = attr == 'text' ? el.text : el.attributes[attr];
  final trimmed = value?.trim();
  return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
}

/// Normalisasi slug agar aman dimasukkan ke template path.
/// Menolak traversal (`..`), skema (`javascript:`, `http:`), dan URL protocol-relative (`//`).
String? normalizeSlug(String raw) {
  var value = raw.trim();
  while (value.startsWith('/')) {
    value = value.substring(1);
  }
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  if (value.isEmpty) return null;
  final lower = value.toLowerCase();
  if (lower.startsWith('javascript:') ||
      lower.startsWith('data:') ||
      lower.startsWith('http:') ||
      lower.startsWith('https:') ||
      raw.trim().startsWith('//') ||
      value.contains('..') ||
      value.contains(r'\') ||
      value.contains('?') ||
      value.contains('#') ||
      value.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
    return null;
  }
  return value;
}

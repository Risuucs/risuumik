import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/config/source_config.dart';
import 'package:risuumik/sources/providers.dart';
import 'package:risuumik/sources/source_error.dart';
import 'package:risuumik/sources/ui/cover_image.dart';

import '../fakes.dart';
import 'fake_source_http.dart';

/// Header permintaan gambar terakhir untuk sampul dari [sourceId].
Future<Map<String, String>> _headers(
  WidgetTester tester,
  String sourceId,
) async {
  final http = FakeSourceHttp((url, headers) => throw const NetworkError());
  final config = SourceConfig.parse(
      File('../docs/sources-example.json').readAsStringSync());
  final store = FakeSourceStore()..configs[config.id] = config;
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sourceStoreProvider.overrideWithValue(store),
      sourceHttpProvider.overrideWithValue(http),
    ],
    child: MaterialApp(
      home: CoverImage(
        sourceId: sourceId,
        url: Uri.https('cdn.example', '/$sourceId.jpg'),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return http.requests.last.headers;
}

void main() {
  testWidgets('sumber impor mengirim Referer dari config', (tester) async {
    final headers = await _headers(tester, 'contoh');
    expect(headers['Referer'], 'https://komik.example/');
    expect(headers['User-Agent'], startsWith('RisuuMik/'));
  });

  testWidgets('MangaDex tanpa Referer', (tester) async {
    final headers = await _headers(tester, 'mangadex');
    expect(headers.containsKey('Referer'), isFalse);
    expect(headers['User-Agent'], startsWith('RisuuMik/'));
  });
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/sources/config/source_config.dart';
import 'package:risuumik/sources/providers.dart';
import 'package:risuumik/sources/source_error.dart';
import 'package:risuumik/sources/ui/import_screen.dart';

import '../fakes.dart';
import 'fake_source_http.dart';

String _json({String id = 'contoh', int version = 1}) => jsonEncode({
      'schema': 1,
      'id': id,
      'name': 'Sumber Contoh',
      'language': 'id',
      'version': version,
      'mirrors': ['https://komik.example'],
      'latest': {
        'path': '/terbaru?page={page}',
        'item': '.kartu',
        'title': {'selector': '.judul'},
        'slug': {'selector': 'a', 'attr': 'href'},
      },
    });

void main() {
  testWidgets('tamu melihat Sumber di Pengaturan tanpa Lapor dan Keluar',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(FakeAuthRepository(), FakeProfileRepository()),
    );
    await tester.pumpAndSettle();

    await bukaTab(tester, 'Profil');
    await tester.tap(find.byKey(const Key('pengaturan')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sumber')), findsOneWidget);
    expect(find.byKey(const Key('lapor-kendala')), findsNothing);
    expect(find.text('Keluar'), findsNothing);
  });

  testWidgets('tempel JSON tampil pratinjau dan baru tersimpan setelah klik simpan',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = FakeSourceStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sourceStoreProvider.overrideWithValue(store)],
        child: const MaterialApp(home: ImportScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('impor-tempel')), _json());
    await tester.tap(find.text('Pratinjau JSON'));
    await tester.pumpAndSettle();

    expect(find.text('Sumber Contoh'), findsOneWidget);
    expect(find.textContaining('Host mirror: komik.example'), findsOneWidget);
    expect(store.configs, isEmpty);

    await tester.ensureVisible(find.byKey(const Key('impor-simpan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('impor-simpan')));
    await tester.pumpAndSettle();
    expect(store.configs.containsKey('contoh'), isTrue);
  });

  testWidgets('id sama atau versi lebih rendah meminta konfirmasi', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = FakeSourceStore();
    store.configs['contoh'] = SourceConfig.parse(_json(version: 3));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sourceStoreProvider.overrideWithValue(store)],
        child: const MaterialApp(home: ImportScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('impor-tempel')),
      _json(version: 2),
    );
    await tester.tap(find.text('Pratinjau JSON'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('impor-simpan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('impor-simpan')));
    await tester.pumpAndSettle();

    expect(find.text('Ganti Sumber?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(store.configs['contoh']!.version, 3);
  });

  testWidgets('deep link https mengisi kolom tanpa request dan http ditolak',
      (tester) async {
    final http = FakeSourceHttp(
      (url, _) => throw ChallengeError(url),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sourceStoreProvider.overrideWithValue(FakeSourceStore()),
          sourceHttpProvider.overrideWithValue(http),
        ],
        child: const MaterialApp(
          home: ImportScreen(initialUrl: 'https://komik.example/s.json'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byKey(const Key('impor-url')));
    expect(field.controller?.text, 'https://komik.example/s.json');
    expect(http.requests, isEmpty);

    await tester.tap(find.byKey(const Key('impor-ambil')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('buka-browser')), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sourceStoreProvider.overrideWithValue(FakeSourceStore()),
          sourceHttpProvider.overrideWithValue(http),
        ],
        child: const MaterialApp(
          home: ImportScreen(initialUrl: 'http://komik.example/s.json'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('https://'), findsWidgets);
  });
}

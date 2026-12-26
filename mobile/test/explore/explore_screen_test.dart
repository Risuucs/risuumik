import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/explore/explore_screen.dart';
import 'package:risuumik/sources/models.dart';
import 'package:risuumik/sources/providers.dart';
import 'package:risuumik/sources/source_adapter.dart';
import 'package:risuumik/sources/source_error.dart';

import '../fakes.dart';

class _FakeSource extends Fake implements ComicSourceAdapter {
  _FakeSource(this.id, this.name);

  @override
  final String id;
  @override
  final String name;

  bool failing = false;

  ComicList _list(String title) {
    if (failing) throw const NetworkError();
    return ComicList(items: [
      ComicSummary(sourceId: id, slug: title, title: title),
    ]);
  }

  @override
  Future<ComicList> getPopular({int page = 1}) async => _list('Populer $id');

  @override
  Future<ComicList> getLatestUpdates({int page = 1}) async =>
      _list('Terbaru $id');

  @override
  Future<ComicList> searchComics(String query, {int page = 1}) async =>
      _list('$query di $id');
}

Future<void> _buka(
  WidgetTester tester,
  List<ComicSourceAdapter> sources,
) async {
  await tester.pumpWidget(ProviderScope(
    retry: (retryCount, error) => null,
    overrides: [
      sourceStoreProvider.overrideWithValue(FakeSourceStore()),
      activeAdaptersProvider.overrideWithValue(sources),
    ],
    child: const MaterialApp(home: ExploreScreen()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  late _FakeSource a;
  late _FakeSource b;

  setUp(() {
    a = _FakeSource('a', 'Sumber A');
    b = _FakeSource('b', 'Sumber B');
  });

  testWidgets('tampilan awal dan chip sumber menyaring', (tester) async {
    await _buka(tester, [a, b]);
    expect(find.text('Katalog Lintas Sumber'), findsOneWidget);
    expect(find.byKey(const Key('chip-semua')), findsOneWidget);
    expect(find.text('Populer a'), findsOneWidget);
    expect(find.text('Populer b'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chip-b')));
    await tester.pumpAndSettle();
    expect(find.text('Populer a'), findsNothing);
    expect(find.text('Populer b'), findsOneWidget);
  });

  testWidgets('pencarian lintas sumber setelah jeda, lalu dihapus',
      (tester) async {
    await _buka(tester, [a, b]);
    await tester.enterText(find.byKey(const Key('cari-explore')), 'naga');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('naga di a'), findsOneWidget);
    expect(find.text('naga di b'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(find.text('Populer a'), findsOneWidget);
  });

  testWidgets('satu sumber gagal, yang lain tetap tampil, bisa dicoba lagi',
      (tester) async {
    b.failing = true;
    await _buka(tester, [a, b]);
    expect(find.text('Populer a'), findsOneWidget);
    expect(
      find.text('Sumber B: Tidak bisa terhubung ke sumber.'),
      findsOneWidget,
    );

    b.failing = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Populer b'), findsOneWidget);
  });

  testWidgets('toggle NOVEL lalu kembali ke KOMIK', (tester) async {
    await _buka(tester, [a]);
    await tester.tap(find.text('NOVEL'));
    await tester.pumpAndSettle();
    expect(find.text('Fitur Novel segera hadir'), findsOneWidget);
    expect(find.text('Populer a'), findsNothing);

    await tester.tap(find.text('KOMIK'));
    await tester.pumpAndSettle();
    expect(find.text('Populer a'), findsOneWidget);
  });

  testWidgets('tanpa sumber aktif', (tester) async {
    await _buka(tester, const []);
    expect(find.text('Belum ada sumber aktif'), findsOneWidget);
    expect(find.text('Atur sumber'), findsOneWidget);
    expect(find.text('Impor sumber'), findsOneWidget);
  });
}

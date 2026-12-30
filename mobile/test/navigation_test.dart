import 'package:flutter_test/flutter_test.dart';
import 'fakes.dart';

void main() {
  testWidgets('lima tab dengan keadaan kosong', (tester) async {
    // Tanpa sumber aktif supaya Explore tidak memanggil jaringan.
    await tester.pumpWidget(buildTestApp(
        FakeAuthRepository(), FakeProfileRepository(),
        sourceStore: FakeSourceStore()
          ..disabled.addAll(['mangadex', 'kiryuu', 'shinigami'])));
    await tester.pumpAndSettle();

    Future<void> buka(String label) => bukaTab(tester, label);

    expect(find.text('Belum ada komik'), findsOneWidget);

    await buka('Explore');
    expect(find.text('Belum ada sumber aktif'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);

    await buka('Pustaka');
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Diunduh'), findsOneWidget);
    expect(find.text('Status Baca'), findsOneWidget);

    await buka('Komunitas');
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('Info'), findsOneWidget);
    expect(find.text('Obrolan'), findsOneWidget);
    expect(find.text('Ulasan'), findsOneWidget);
    expect(find.text('Cari Member'), findsOneWidget);

    await buka('Profil');
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });
}

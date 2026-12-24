import 'package:flutter_test/flutter_test.dart';
import 'fakes.dart';

void main() {
  testWidgets('lima tab dengan keadaan kosong', (tester) async {
    await tester.pumpWidget(
        buildTestApp(FakeAuthRepository(), FakeProfileRepository()));
    await tester.pumpAndSettle();

    Future<void> buka(String label) => bukaTab(tester, label);

    expect(find.text('Belum ada komik'), findsOneWidget);

    await buka('Jadwal');
    expect(find.text('Belum ada jadwal'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Favorit'), findsOneWidget);

    await buka('Riwayat');
    expect(find.text('Belum ada riwayat'), findsOneWidget);

    await buka('Koleksi');
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Diunduh'), findsOneWidget);
    expect(find.text('Status Baca'), findsOneWidget);

    await buka('Profil');
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });
}

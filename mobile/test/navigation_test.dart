import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/app.dart';
import 'package:risuumik/core/shell.dart';

void main() {
  testWidgets('lima tab dengan keadaan kosong', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: RisuuMikApp()));
    await tester.pumpAndSettle();

    Future<void> buka(String label) async {
      await tester.tap(find.descendant(
          of: find.byType(BottomBar), matching: find.text(label)));
      await tester.pumpAndSettle();
    }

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

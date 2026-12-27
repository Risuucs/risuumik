import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/comic/presence.dart';

void main() {
  testWidgets('menit dihitung hanya saat membaca di depan', (tester) async {
    var menit = 0;
    final presence = ReadingPresence(null, onMinute: () => menit++);

    presence.enter();
    await tester.pump(const Duration(minutes: 2));
    expect(menit, 2);

    // Pindah chapter: reader baru masuk sebelum yang lama keluar.
    await tester.pump(const Duration(seconds: 40));
    presence.enter();
    presence.exit();
    await tester.pump(const Duration(seconds: 20));
    expect(menit, 3);

    presence.setForeground(false);
    await tester.pump(const Duration(minutes: 5));
    expect(menit, 3);

    presence.setForeground(true);
    await tester.pump(const Duration(minutes: 1));
    expect(menit, 4);

    presence.exit();
    await tester.pump(const Duration(minutes: 5));
    expect(menit, 4);
  });
}

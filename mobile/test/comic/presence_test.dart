import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/comic/presence.dart';

void main() {
  test('satu koneksi selama membaca di depan', () {
    var joins = 0;
    var leaves = 0;
    final presence = ReadingPresence(() {
      joins++;
      return () => leaves++;
    });

    presence.enter();
    presence.enter(); // Pindah chapter.
    presence.exit();
    expect((joins, leaves), (1, 0));

    presence.setForeground(false);
    presence.setForeground(true);
    expect((joins, leaves), (2, 1));

    presence.exit();
    expect((joins, leaves), (2, 2));
  });
}

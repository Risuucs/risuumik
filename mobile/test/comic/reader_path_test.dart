import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/comic/reader_screen.dart';

void main() {
  test('slug bergaris miring tetap satu segmen', () {
    expect(readerPath('x', 'a/b', 'c/d'), '/baca/x/a%2Fb/c%2Fd');
  });
}

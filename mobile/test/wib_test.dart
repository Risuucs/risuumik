import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/wib.dart';

void main() {
  test('jam 17:00 UTC sudah hari berikutnya di WIB', () {
    expect(todayWib(DateTime.utc(2026, 12, 25, 17)), DateTime.utc(2026, 12, 26));
  });

  test('minggu dimulai hari Minggu, 7 hari', () {
    final w = weekOf(DateTime.utc(2026, 12, 25, 3)); // Jumat
    expect(w.length, 7);
    expect(w.first, DateTime.utc(2026, 12, 20));
    expect(w.last, DateTime.utc(2026, 12, 26));
  });

  test('Minggu WIB memulai minggu baru', () {
    expect(weekOf(DateTime.utc(2026, 12, 26, 17)).first,
        DateTime.utc(2026, 12, 27));
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:risuumik/features/profile/avatar_image.dart';
import 'package:risuumik/features/profile/avatar_repository.dart';

Uint8List _png(int width, int height) =>
    img.encodePng(img.Image(width: width, height: height));

void _cek(Uint8List hasil) {
  expect(hasil.sublist(0, 2), [0xFF, 0xD8]);
  expect(hasil.length, lessThan(2 * 1024 * 1024));
  final gambar = img.decodeJpg(hasil)!;
  expect((gambar.width, gambar.height), (512, 512));
}

void main() {
  test('PNG 300x100 menjadi JPEG 512x512', () {
    _cek(prepareAvatar(_png(300, 100)));
  });

  test('gambar 4000x3000 menjadi 512x512', () {
    _cek(prepareAvatar(_png(4000, 3000)));
  });

  test('orientasi EXIF dihormati dan EXIF dibuang', () {
    // Kiri merah, kanan biru; orientasi 6 = putar 90 derajat searah jarum jam.
    final sumber = img.Image(width: 200, height: 100);
    img.fillRect(sumber,
        x1: 0, y1: 0, x2: 99, y2: 99, color: img.ColorRgb8(255, 0, 0));
    img.fillRect(sumber,
        x1: 100, y1: 0, x2: 199, y2: 99, color: img.ColorRgb8(0, 0, 255));
    sumber.exif.imageIfd.orientation = 6;

    final hasil = img.decodeJpg(prepareAvatar(img.encodeJpg(sumber)))!;

    final atas = hasil.getPixel(256, 50);
    final bawah = hasil.getPixel(256, 460);
    expect(atas.r, greaterThan(atas.b));
    expect(bawah.b, greaterThan(bawah.r));
    expect(hasil.exif.imageIfd.hasOrientation, isFalse);
  });

  test('bytes acak, GIF, dan file rusak ditolak', () {
    final gif = img.encodeGif(img.Image(width: 10, height: 10));
    final rusak = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0x00, 0x01]);
    for (final bytes in [
      Uint8List.fromList(List.generate(100, (i) => i)),
      Uint8List(0),
      gif,
      rusak,
    ]) {
      expect(() => prepareAvatar(bytes), throwsA(isA<AvatarFormatException>()));
    }
  });

  test('versionedUrl berbeda untuk waktu berbeda', () {
    const url = 'https://x.co/a.jpg';
    final a = versionedUrl(url, DateTime.utc(2026, 12, 25));
    final b = versionedUrl(url, DateTime.utc(2026, 12, 26));
    expect(a, startsWith('$url?v='));
    expect(a, isNot(b));
  });
}

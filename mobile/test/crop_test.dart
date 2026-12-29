import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:risuumik/features/profile/avatar_image.dart';
import 'package:risuumik/features/profile/crop.dart';

void main() {
  test('sisi terpendek selalu menutup bingkai', () {
    expect(shownSize(300, 100, 1), (width: 3.0, height: 1.0));
    expect(shownSize(100, 400, 2), (width: 2.0, height: 8.0));
  });

  test('zoom dibatasi 1-3 dan geseran tidak meninggalkan celah', () {
    expect(clampCrop(300, 100, (zoom: 0.2, x: 9, y: 9)),
        (zoom: 1.0, x: 1.0, y: 0.0));
    expect(clampCrop(300, 100, (zoom: 9, x: -9, y: 9)),
        (zoom: 3.0, x: -4.0, y: 1.0));
  });

  test('zoomAt menjaga titik tumpu', () {
    final c = zoomAt(100, 100, kStartCrop, 2, atX: 0.25, atY: -0.25);
    expect(c, (zoom: 2.0, x: -0.25, y: 0.25));
  });

  test('cropSource dalam piksel asli', () {
    expect(cropSource(300, 100, kStartCrop), (x: 100.0, y: 0.0, side: 100.0));
    expect(cropSource(300, 100, (zoom: 2, x: 0.5, y: 0)),
        (x: 100.0, y: 25.0, side: 50.0));
  });

  test('prepareAvatar mengikuti geseran', () {
    // Kiri merah, kanan biru.
    final sumber = img.Image(width: 200, height: 100);
    img.fillRect(sumber,
        x1: 0, y1: 0, x2: 99, y2: 99, color: img.ColorRgb8(255, 0, 0));
    img.fillRect(sumber,
        x1: 100, y1: 0, x2: 199, y2: 99, color: img.ColorRgb8(0, 0, 255));
    final Uint8List png = img.encodePng(sumber);

    // Gambar digeser ke kiri penuh: yang terlihat bagian kanan.
    final hasil = img.decodeJpg(prepareAvatar(png, (zoom: 1, x: -0.5, y: 0)))!;
    expect((hasil.width, hasil.height), (512, 512));
    final tengah = hasil.getPixel(256, 256);
    expect(tengah.b, greaterThan(tengah.r));
  });

  test('bagian bening diberi warna latar; ukuran sumber dilaporkan', () {
    final bening = img.Image(width: 40, height: 20, numChannels: 4);
    final source = readAvatarSource(img.encodePng(bening));
    expect((source.width, source.height), (40, 20));
    final pixel = img.decodeJpg(source.image)!.getPixel(10, 10);
    expect(pixel.r, closeTo(0x0B, 4));
    expect(pixel.b, closeTo(0x17, 4));
  });
}

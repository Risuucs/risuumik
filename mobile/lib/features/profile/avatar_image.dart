import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'crop.dart';

const kAvatarSize = 512;

class AvatarFormatException implements Exception {}

/// Gambar yang sudah tegak untuk layar crop, beserta ukurannya.
typedef AvatarSource = ({Uint8List image, int width, int height});

/// Tegakkan sesuai EXIF dan isi bagian bening dengan warna latar.
/// Hanya menerima JPEG, PNG, dan WebP.
img.Image _decodeUpright(Uint8List source) {
  if (!_isSupported(source)) throw AvatarFormatException();
  final img.Image? decoded;
  try {
    decoded = img.decodeImage(source, frame: 0);
  } catch (_) {
    throw AvatarFormatException();
  }
  if (decoded == null) throw AvatarFormatException();

  final upright = img.bakeOrientation(decoded).convert(
      format: img.Format.uint8, numChannels: decoded.hasAlpha ? 4 : 3);
  if (!decoded.hasAlpha) return upright;
  // JPEG tanpa transparansi: sama dengan web, bukan hitam.
  final flat = img.Image(width: upright.width, height: upright.height);
  img.fill(flat, color: img.ColorRgb8(0x0B, 0x0F, 0x17));
  return img.compositeImage(flat, upright);
}

Uint8List _encode(img.Image image, int quality) {
  // Bucket publik: jangan ikut unggah EXIF (lokasi, perangkat).
  image.exif = img.ExifData();
  return img.encodeJpg(image, quality: quality);
}

AvatarSource readAvatarSource(Uint8List source) {
  final upright = _decodeUpright(source);
  return (
    image: _encode(upright, 95),
    width: upright.width,
    height: upright.height,
  );
}

/// Potong bagian yang dipilih lalu ubah ke JPEG 512x512 tanpa EXIF.
Uint8List prepareAvatar(Uint8List source, [Crop crop = kStartCrop]) {
  final upright = _decodeUpright(source);
  final area = cropSource(upright.width, upright.height, crop);
  final side = area.side
      .round()
      .clamp(1, math.min(upright.width, upright.height))
      .toInt();
  final square = img.copyResize(
    img.copyCrop(upright,
        x: area.x.round().clamp(0, upright.width - side).toInt(),
        y: area.y.round().clamp(0, upright.height - side).toInt(),
        width: side,
        height: side),
    width: kAvatarSize,
    height: kAvatarSize,
    interpolation: img.Interpolation.average,
  );
  return _encode(square, 85);
}

bool _isSupported(Uint8List b) {
  bool at(int offset, List<int> magic) {
    if (b.length < offset + magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (b[offset + i] != magic[i]) return false;
    }
    return true;
  }

  return at(0, const [0xFF, 0xD8, 0xFF]) || // JPEG
      at(0, const [0x89, 0x50, 0x4E, 0x47]) || // PNG
      (at(0, const [0x52, 0x49, 0x46, 0x46]) && // RIFF....WEBP
          at(8, const [0x57, 0x45, 0x42, 0x50]));
}

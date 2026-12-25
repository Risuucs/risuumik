import 'dart:typed_data';

import 'package:image/image.dart' as img;

const kAvatarSize = 512;

class AvatarFormatException implements Exception {}

/// Potong persegi dari tengah, tegakkan sesuai EXIF, ubah ke JPEG 512x512.
/// Hanya menerima JPEG, PNG, dan WebP.
Uint8List prepareAvatar(Uint8List source) {
  if (!_isSupported(source)) throw AvatarFormatException();
  final img.Image? decoded;
  try {
    decoded = img.decodeImage(source);
  } catch (_) {
    throw AvatarFormatException();
  }
  if (decoded == null) throw AvatarFormatException();

  final upright = img
      .bakeOrientation(decoded)
      .convert(format: img.Format.uint8, numChannels: 3);
  final side =
      upright.width < upright.height ? upright.width : upright.height;
  final square = img.copyResize(
    img.copyCrop(upright,
        x: (upright.width - side) ~/ 2,
        y: (upright.height - side) ~/ 2,
        width: side,
        height: side),
    width: kAvatarSize,
    height: kAvatarSize,
    interpolation: img.Interpolation.average,
  );
  // Bucket publik: jangan ikut unggah EXIF (lokasi, perangkat).
  square.exif = img.ExifData();
  return img.encodeJpg(square, quality: 85);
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

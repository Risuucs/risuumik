import 'dart:typed_data';

abstract class AvatarRepository {
  /// Unggah avatar dan kembalikan URL publik berversi.
  Future<String> upload(String userId, Uint8List jpeg);
}

/// Penanda versi supaya cache tidak menampilkan foto lama.
String versionedUrl(String publicUrl, DateTime now) =>
    '$publicUrl?v=${now.millisecondsSinceEpoch}';

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

abstract class AvatarPicker {
  /// null berarti dibatalkan.
  Future<Uint8List?> pick();
}

class ImagePickerAvatarPicker implements AvatarPicker {
  @override
  Future<Uint8List?> pick() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 2048, maxHeight: 2048);
    return file?.readAsBytes();
  }
}

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../net/source_http.dart';
import '../providers.dart';

typedef ImageResult = void Function(bool ok, int bytes, Duration took);

/// Gambar sumber lewat `SourceHttp` (DoH dan header sumber), dengan cache
/// memori bawaan Flutter.
class SourceImage extends ConsumerWidget {
  const SourceImage({
    super.key,
    required this.url,
    this.headers = const {},
    this.onResult,
    this.fit = BoxFit.cover,
  });

  final Uri url;
  final Map<String, String> headers;

  /// Dipanggil sekali per pengambilan jaringan (tidak saat dari cache).
  final ImageResult? onResult;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Halaman unduhan dibaca langsung dari HP.
    if (url.isScheme('file')) {
      return Image.file(
        File.fromUri(url),
        fit: fit,
        errorBuilder: (context, error, stack) =>
            const Center(child: Icon(Icons.broken_image_outlined)),
      );
    }
    return Image(
      image: _SourceImageProvider(
          url, headers, ref.watch(sourceHttpProvider), onResult),
      fit: fit,
      frameBuilder: (context, child, frame, sync) => sync || frame != null
          ? child
          : const Center(child: CircularProgressIndicator()),
      errorBuilder: (context, error, stack) =>
          const Center(child: Icon(Icons.broken_image_outlined)),
    );
  }
}

class _SourceImageProvider extends ImageProvider<_SourceImageProvider> {
  _SourceImageProvider(this.url, this.headers, this.http, this.onResult);

  final Uri url;
  final Map<String, String> headers;
  final SourceHttp http;
  final ImageResult? onResult;

  @override
  Future<_SourceImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture(this);
  }

  @override
  ImageStreamCompleter loadImage(
      _SourceImageProvider key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _load(key, decode),
      scale: 1,
    );
  }

  Future<ui.Codec> _load(
      _SourceImageProvider key, ImageDecoderCallback decode) async {
    final watch = Stopwatch()..start();
    try {
      final response = await http.get(url, headers: headers);
      onResult?.call(true, response.bytes.length, watch.elapsed);
      return await decode(
          await ui.ImmutableBuffer.fromUint8List(response.bytes));
    } catch (_) {
      onResult?.call(false, 0, watch.elapsed);
      // Jangan simpan kegagalan di cache.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) {
    return other is _SourceImageProvider &&
        other.url == url &&
        mapEquals(other.headers, headers);
  }

  @override
  int get hashCode => Object.hash(
        url,
        Object.hashAllUnordered(
            headers.entries.map((e) => Object.hash(e.key, e.value))),
      );
}

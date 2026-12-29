/// Hitungan crop 1:1; port dari `web/src/lib/crop.ts`. `x`/`y` adalah geseran
/// pusat gambar dari pusat bingkai, dalam satuan sisi bingkai, sehingga tidak
/// bergantung ukuran layar.
library;

import 'dart:math' as math;

const kMaxZoom = 3.0;

typedef Crop = ({double zoom, double x, double y});

const Crop kStartCrop = (zoom: 1, x: 0, y: 0);

/// Ukuran gambar dalam satuan sisi bingkai; sisi terpendek selalu menutup
/// bingkai.
({double width, double height}) shownSize(int width, int height, double zoom) {
  final short = math.min(width, height);
  return (width: width / short * zoom, height: height / short * zoom);
}

double _within(double value, double length) =>
    math.min((length - 1) / 2, math.max((1 - length) / 2, value));

Crop clampCrop(int width, int height, Crop crop) {
  final zoom = math.min(kMaxZoom, math.max(1.0, crop.zoom));
  final shown = shownSize(width, height, zoom);
  return (
    zoom: zoom,
    x: _within(crop.x, shown.width),
    y: _within(crop.y, shown.height),
  );
}

/// Ubah zoom dengan titik ([atX], [atY]) dari pusat bingkai tetap di tempatnya.
Crop zoomAt(
  int width,
  int height,
  Crop crop,
  double zoom, {
  double atX = 0,
  double atY = 0,
}) {
  final next = math.min(kMaxZoom, math.max(1.0, zoom));
  final ratio = next / crop.zoom;
  return clampCrop(width, height, (
    zoom: next,
    x: atX - (atX - crop.x) * ratio,
    y: atY - (atY - crop.y) * ratio,
  ));
}

/// Persegi sumber (piksel gambar asli) yang terlihat di bingkai.
({double x, double y, double side}) cropSource(
    int width, int height, Crop crop) {
  final side = math.min(width, height) / crop.zoom;
  return (
    x: width / 2 - side / 2 - crop.x * side,
    y: height / 2 - side / 2 - crop.y * side,
    side: side,
  );
}

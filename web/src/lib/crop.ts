/**
 * Hitungan crop 1:1. `x`/`y` adalah geseran pusat gambar dari pusat bingkai,
 * dalam satuan sisi bingkai, sehingga tidak bergantung ukuran layar.
 */
export const MAX_ZOOM = 3;
export const START = { zoom: 1, x: 0, y: 0 };
export type Crop = typeof START;
export type Size = { width: number; height: number };

/** Ukuran gambar dalam satuan sisi bingkai; sisi terpendek selalu menutup bingkai. */
export function shownSize({ width, height }: Size, zoom: number) {
  const short = Math.min(width, height);
  return { width: (width / short) * zoom, height: (height / short) * zoom };
}

export function clampCrop(size: Size, crop: Crop): Crop {
  const zoom = Math.min(MAX_ZOOM, Math.max(1, crop.zoom));
  const shown = shownSize(size, zoom);
  const within = (value: number, length: number) => Math.min((length - 1) / 2, Math.max((1 - length) / 2, value)) || 0;
  return { zoom, x: within(crop.x, shown.width), y: within(crop.y, shown.height) };
}

/** Ubah zoom dengan titik `at` (dari pusat bingkai) tetap di tempatnya. */
export function zoomAt(size: Size, crop: Crop, zoom: number, at = { x: 0, y: 0 }): Crop {
  const next = Math.min(MAX_ZOOM, Math.max(1, zoom));
  const ratio = next / crop.zoom;
  return clampCrop(size, { zoom: next, x: at.x - (at.x - crop.x) * ratio, y: at.y - (at.y - crop.y) * ratio });
}

/** Persegi sumber (piksel gambar asli) yang terlihat di bingkai. */
export function cropSource({ width, height }: Size, crop: Crop) {
  const side = Math.min(width, height) / crop.zoom;
  return { x: width / 2 - side / 2 - crop.x * side, y: height / 2 - side / 2 - crop.y * side, side };
}

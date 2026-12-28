import assert from "node:assert/strict";
import { test } from "node:test";
import { clampCrop, cropSource, START, zoomAt } from "../src/lib/crop.ts";

const wide = { width: 2000, height: 1000 };

test("awal: tengah, sisi terpendek penuh", () => {
  assert.deepEqual(cropSource(wide, START), { x: 500, y: 0, side: 1000 });
});

test("geser dibatasi agar bingkai selalu terisi", () => {
  assert.deepEqual(clampCrop(wide, { zoom: 1, x: 9, y: 9 }), { zoom: 1, x: 0.5, y: 0 });
  assert.deepEqual(cropSource(wide, clampCrop(wide, { zoom: 1, x: 9, y: 0 })), { x: 0, y: 0, side: 1000 });
  assert.deepEqual(cropSource(wide, clampCrop(wide, { zoom: 1, x: -9, y: 0 })), { x: 1000, y: 0, side: 1000 });
});

test("zoom 1x sampai 3x", () => {
  assert.equal(clampCrop(wide, { zoom: 0.2, x: 0, y: 0 }).zoom, 1);
  assert.equal(clampCrop(wide, { zoom: 9, x: 0, y: 0 }).zoom, 3);
  assert.equal(cropSource(wide, { zoom: 2, x: 0, y: 0 }).side, 500);
});

test("zoom menahan titik di bawah jari", () => {
  const at = { x: 0.25, y: -0.25 };
  const before = cropSource(wide, START);
  const after = cropSource(wide, zoomAt(wide, START, 2, at));
  const pixel = (c: typeof before) => [c.x + (at.x + 0.5) * c.side, c.y + (at.y + 0.5) * c.side];
  assert.deepEqual(pixel(after), pixel(before));
});

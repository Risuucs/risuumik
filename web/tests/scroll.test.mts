import assert from "node:assert/strict";
import { test } from "node:test";
import { dockVisible, navHidden, nextScroll, SCROLL_START } from "../src/lib/scroll.ts";

const run = (ys: number[], max = 3000) => ys.reduce((s, y) => nextScroll(s, y, max), SCROLL_START);

test("ambang scrolled > 40px", () => {
  assert.equal(run([40]).scrolled, false);
  assert.equal(run([41]).scrolled, true);
});

test("gerak kecil tidak mengubah arah (deadzone 10px)", () => {
  assert.equal(run([500, 495, 500, 491]).direction, "down");
  assert.equal(run([500, 490]).direction, "up");
  // dihitung dari titik terjauh, bukan dari posisi terakhir
  assert.equal(run([500, 560, 555, 550]).direction, "up");
  assert.equal(run([500, 400, 405, 410]).direction, "down");
});

test("atBottom kurang dari 80px dari dasar; pantulan iOS dijepit", () => {
  assert.equal(run([2920]).atBottom, false);
  assert.equal(run([2921]).atBottom, true);
  assert.equal(run([3000, 3040, 3000]).direction, "down");
  assert.equal(run([200, -30]).y, 0);
});

test("bottom nav sembunyi hanya saat turun", () => {
  assert.equal(navHidden(run([50]), false), false);
  assert.equal(navHidden(run([500]), false), true);
  assert.equal(navHidden(run([500]), true), false, "input/dialog terbuka");
  assert.equal(navHidden(run([500, 400]), false), false);
  assert.equal(navHidden(run([2990]), false), false, "dasar halaman");
});

test("dock muncul saat naik atau di dasar, tidak di atas", () => {
  assert.equal(dockVisible(run([500]), false), false);
  assert.equal(dockVisible(run([500, 400]), false), true);
  assert.equal(dockVisible(run([500, 400]), true), false);
  assert.equal(dockVisible(run([500, 120]), false), false);
  assert.equal(dockVisible(run([2990]), false), true);
  assert.equal(dockVisible(run([90], 100), false), false, "halaman pendek");
});

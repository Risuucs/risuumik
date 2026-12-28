import assert from "node:assert/strict";
import { test } from "node:test";
import { banDuration, dateTime, formatRemainingBan, isBanExpired } from "../src/lib/ban.ts";

const now = Date.parse("2026-12-28T06:00:00Z");
const after = (minutes: number) => new Date(now + minutes * 60_000).toISOString();

test("sisa menit", () => {
  assert.equal(formatRemainingBan(after(56), now), "Sisa 56 menit");
  assert.equal(formatRemainingBan(after(0.5), now), "Sisa 1 menit");
});

test("sisa jam", () => {
  assert.equal(formatRemainingBan(after(130), now), "Sisa 2 jam 10 menit");
  assert.equal(formatRemainingBan(after(60), now), "Sisa 1 jam");
});

test("sisa hari", () => {
  assert.equal(formatRemainingBan(after(3 * 1440), now), "Sisa 3 hari");
  assert.equal(formatRemainingBan(after(1440 + 125), now), "Sisa 1 hari 2 jam");
});

test("blokir kedaluwarsa", () => {
  assert.equal(formatRemainingBan(after(-1), now), "Sudah berakhir");
  assert.equal(formatRemainingBan(after(0), now), "Sudah berakhir");
  assert.equal(isBanExpired(after(-1), now), true);
  assert.equal(isBanExpired(after(1), now), false);
});

test("blokir permanen", () => {
  assert.equal(formatRemainingBan(null, now), "Permanen");
  assert.equal(isBanExpired(null, now), false);
});

test("waktu akhir ditulis dalam WIB", () => {
  assert.match(dateTime("2026-12-28T07:07:00Z"), /^28 Des 2026.*14[.:]07 WIB$/);
});

test("durasi log", () => {
  assert.equal(banDuration(null), "Permanen");
  assert.equal(banDuration(168), "7 Hari");
  assert.equal(banDuration(5), "5 jam");
});

import assert from "node:assert/strict";
import { test } from "node:test";
import { banDuration, banText } from "../src/lib/ban.ts";

test("pesan blokir sementara menyebut waktu akhir dalam WIB", () => {
  assert.match(banText("2027-01-05T10:00:00Z"), /sampai 5 Jan 2027.*17[.:]00 WIB\.$/);
});

test("blokir permanen tidak menyebut tanggal", () => {
  assert.doesNotMatch(banText(null), /sampai/);
});

test("durasi log", () => {
  assert.equal(banDuration(null), "Permanen");
  assert.equal(banDuration(168), "7 Hari");
  assert.equal(banDuration(5), "5 jam");
});

import assert from "node:assert/strict";
import { test } from "node:test";
import { followState, profileHref, tagNumber } from "../src/lib/social.ts";

test("empat keadaan tombol ikuti", () => {
  assert.equal(followState(false, false).label, "Ikuti");
  assert.equal(followState(true, false).label, "Mengikuti");
  assert.equal(followState(false, true).label, "Ikuti Balik");
  assert.equal(followState(true, true).label, "Teman");
});

test("nomor profil dari URL", () => {
  assert.equal(tagNumber("1"), 1);
  assert.equal(tagNumber("42"), 42);
  for (const bad of ["", "0", "01", "-1", "1.5", "1e3", "abc", "#1", "1234567890"]) {
    assert.equal(tagNumber(bad), null, bad);
  }
});

test("tautan profil hanya untuk tag bernomor", () => {
  assert.equal(profileHref("#12"), "/u/12");
  for (const bad of [null, undefined, "", "#", "#abc", "sementara-x"]) assert.equal(profileHref(bad), null);
});

import assert from "node:assert/strict";
import { test } from "node:test";
import { handleTag, identityError } from "../src/lib/identity.ts";

test("Nama dan username yang sah", () => {
  assert.equal(identityError("Paduka Risuu", "paduka.risuu_1"), null);
  assert.equal(identityError("a", "abc"), null);
  assert.equal(identityError("x".repeat(30), "y".repeat(24)), null);
});

test("Nama kosong atau terlalu panjang ditolak", () => {
  for (const name of ["", "   ", "x".repeat(31)]) assert.match(identityError(name, "abc") ?? "", /^Nama /, name);
});

test("username hanya huruf kecil, angka, titik, garis bawah, 3-24", () => {
  for (const bad of ["ab", "y".repeat(25), "Paduka", "ada spasi", "@paduka", "a-b", "é_é"]) {
    assert.match(identityError("Nama", bad) ?? "", /^Username /, bad);
  }
});

test("handle dan nomor", () => {
  assert.equal(handleTag("paduka", "#1"), "@paduka #1");
});

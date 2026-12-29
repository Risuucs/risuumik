import assert from "node:assert/strict";
import { test } from "node:test";
import { DISMISSED_KEY, isExcluded, isReviewTab, rememberDismissed, wasDismissed } from "../src/lib/announcement.ts";

test("reader, admin, dan auth dikecualikan", () => {
  for (const path of ["/baca/abc", "/admin", "/auth/callback"]) assert.equal(isExcluded(path), true, path);
  for (const path of ["/", "/komik", "/komik/x", "/komunitas", "/tentang", "/administrasi"]) assert.equal(isExcluded(path), false, path);
});

test("tanda tutup disimpan sebagai '1'", () => {
  const data = new Map<string, string>();
  const storage = () => ({ getItem: (k: string) => data.get(k) ?? null, setItem: (k: string, v: string) => { data.set(k, v); } }) as Storage;
  assert.equal(wasDismissed(storage), false);
  rememberDismissed(storage);
  assert.equal(data.get(DISMISSED_KEY), "1");
  assert.equal(wasDismissed(storage), true);
});

test("penyimpanan yang ditolak tidak melempar", () => {
  const blocked = (): Storage => { throw new Error("SecurityError"); };
  assert.equal(wasDismissed(blocked), false);
  assert.doesNotThrow(() => rememberDismissed(blocked));
});

test("tab Statistik & Ulasan", () => {
  assert.equal(isReviewTab("/komunitas", ""), true);
  assert.equal(isReviewTab("/komunitas", "?tab=ulasan"), true);
  assert.equal(isReviewTab("/komunitas", "?tab=obrolan"), false);
  assert.equal(isReviewTab("/komunitas", "?tab=member"), false);
  assert.equal(isReviewTab("/", ""), false);
});

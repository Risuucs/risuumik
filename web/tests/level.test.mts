import assert from "node:assert/strict";
import { test } from "node:test";
import { accountAge, badgeFor, joinedDate, levelFor, levelProgress, nextTitle, TITLE_LIST, titleFor } from "../src/lib/level.ts";

test("level dan gelar di batas tepi", () => {
  const cases: [number, number, string][] = [
    [0, 1, "Rakyat"], [99, 1, "Rakyat"], [100, 2, "Rakyat"], [899, 9, "Rakyat"], [900, 10, "Knight"],
    [1000, 11, "Knight"], [4899, 49, "Knight"], [4900, 50, "Baron"], [14899, 149, "Baron"], [14900, 150, "Viscount"],
    [24899, 249, "Viscount"], [24900, 250, "Count"], [39899, 399, "Count"], [39900, 400, "Marquess"],
    [54899, 549, "Marquess"], [54900, 550, "Duke"], [69899, 699, "Duke"], [69900, 700, "Prince"],
    [84899, 849, "Prince"], [84900, 850, "King"], [99899, 999, "King"], [99900, 1000, "Emperor"],
    [150000, 1000, "Emperor"],
  ];
  for (const [exp, level, title] of cases) {
    assert.equal(levelFor(exp), level, `level ${exp}`);
    assert.equal(titleFor(levelFor(exp)), title, `gelar ${exp}`);
  }
});

test("Developer tidak bergantung level", () => {
  assert.equal(titleFor(1, true), "Developer");
  assert.equal(titleFor(1000, true), "Developer");
});

test("progres bar", () => {
  assert.deepEqual(levelProgress(140), { level: 2, total: 140, max: false, current: 40, remaining: 60, ratio: 0.4 });
  const max = levelProgress(150000);
  assert.deepEqual([max.max, max.ratio, max.remaining, max.total], [true, 1, 0, 150000]);
  assert.equal(levelProgress(-5).total, 0);
});

test("umur akun memakai kalender WIB", () => {
  const age = (from: string, to: string) => accountAge(from, new Date(to));
  assert.equal(age("2026-12-27T01:00:00+07:00", "2026-12-27T23:00:00+07:00"), "Baru bergabung");
  assert.equal(age("2026-12-26T23:59:00+07:00", "2026-12-27T00:01:00+07:00"), "1 hari");
  assert.equal(age("2026-12-22T10:00:00+07:00", "2026-12-27T10:00:00+07:00"), "5 hari");
  assert.equal(age("2026-10-27T10:00:00+07:00", "2026-12-27T10:00:00+07:00"), "2 bulan");
  assert.equal(age("2027-01-31T10:00:00+07:00", "2027-02-28T10:00:00+07:00"), "1 bulan");
  assert.equal(age("2025-09-27T10:00:00+07:00", "2026-12-27T10:00:00+07:00"), "1 thn 3 bln");
  assert.equal(age("2025-12-27T10:00:00+07:00", "2026-12-27T10:00:00+07:00"), "1 thn");
  assert.equal(joinedDate("2026-12-26T20:00:00Z"), "27 Des 2026");
});

const hex = /#[0-9A-F]{6}/g;
const luminance = (color: string) => {
  const [r, g, b] = [1, 3, 5].map((i) => {
    const c = parseInt(color.slice(i, i + 2), 16) / 255;
    return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};

test("sebelas badge lengkap, unik, dan kontras dengan teks putih", () => {
  const badges = [1, 10, 50, 150, 250, 400, 550, 700, 850, 1000].map((level) => badgeFor(level));
  badges.push(badgeFor(1, true));
  assert.deepEqual(badges.map((b) => b.title),
    ["Rakyat", "Knight", "Baron", "Viscount", "Count", "Marquess", "Duke", "Prince", "King", "Emperor", "Developer"]);
  assert.equal(new Set(badges.map((b) => b.icon)).size, 11);
  for (const b of badges) {
    assert.match(b.border, /^#[0-9A-F]{6}$/);
    const colors = b.background.match(hex);
    assert.ok(colors, b.title);
    for (const c of colors) assert.ok(1.05 / (luminance(c) + 0.05) >= 4.5, `${b.title} ${c}`);
    assert.equal(b.glow, b.title === "King" || b.title === "Emperor", b.title);
  }
});

test("badge aman saat data kosong", () => {
  for (const level of [null, undefined, NaN, 0, -3]) assert.equal(badgeFor(level, null).title, "Rakyat", `${level}`);
  assert.equal(badgeFor(null, true).title, "Developer");
});

test("daftar gelar: rentang, EXP minimal, dan 11 gelar", () => {
  assert.deepEqual(TITLE_LIST.map((t) => [t.title, t.minLevel, t.maxLevel, t.minExp]), [
    ["Rakyat", 1, 9, 0], ["Knight", 10, 49, 900], ["Baron", 50, 149, 4900], ["Viscount", 150, 249, 14900],
    ["Count", 250, 399, 24900], ["Marquess", 400, 549, 39900], ["Duke", 550, 699, 54900],
    ["Prince", 700, 849, 69900], ["King", 850, 999, 84900], ["Emperor", 1000, 1000, 99900],
  ]);
  assert.equal(new Set([...TITLE_LIST.map((t) => t.title), titleFor(1, true)]).size, 11);
  for (const t of TITLE_LIST) assert.equal(titleFor(levelFor(t.minExp)), t.title);
});

test("gelar berikutnya", () => {
  assert.deepEqual(nextTitle(1065), { title: "Baron", levels: 39, exp: 3835 });
  assert.deepEqual(nextTitle(-5), { title: "Knight", levels: 9, exp: 900 });
  assert.deepEqual(nextTitle(99899), { title: "Emperor", levels: 1, exp: 1 });
  assert.equal(nextTitle(99900), null);
  assert.equal(nextTitle(150000), null);
  // Developer tetap punya peringkat level di baliknya.
  assert.equal(titleFor(1, true), "Developer");
  assert.equal(nextTitle(0)?.title, "Knight");
});

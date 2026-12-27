import assert from "node:assert/strict";
import { test } from "node:test";
import { accountAge, joinedDate, levelFor, levelProgress, titleFor } from "../src/lib/level.ts";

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

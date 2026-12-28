/** Satu sumber aturan level, gelar, dan umur akun. Sama dengan `0012_exp_gelar.sql`. */

export const EXP_PER_LEVEL = 100;
export const MAX_LEVEL = 1000;
export const EXP_CHAPTER = 20;
export const EXP_COMMENT = 5;
export const EXP_WEB_REVIEW = 1000;

export const levelFor = (exp: number) => Math.min(MAX_LEVEL, Math.floor(Math.max(exp, 0) / EXP_PER_LEVEL) + 1);

export function levelProgress(exp: number) {
  const total = Math.max(exp, 0);
  const level = levelFor(total);
  const max = level === MAX_LEVEL;
  const current = max ? EXP_PER_LEVEL : total % EXP_PER_LEVEL;
  return { level, total, max, current, remaining: EXP_PER_LEVEL - current, ratio: current / EXP_PER_LEVEL };
}

/** Level terendah tiap gelar, dari yang tertinggi. */
const TITLES = [
  [1000, "Emperor"], [850, "King"], [700, "Prince"], [550, "Duke"], [400, "Marquess"],
  [250, "Count"], [150, "Viscount"], [50, "Baron"], [10, "Knight"], [1, "Rakyat"],
] as const;

/** Daftar gelar level dari yang terendah, untuk ditampilkan. `Developer` di luar daftar ini. */
export const TITLE_LIST = [...TITLES].reverse().map(([minLevel, title], i, all) => ({
  title,
  minLevel,
  maxLevel: i + 1 < all.length ? all[i + 1][0] - 1 : MAX_LEVEL,
  minExp: (minLevel - 1) * EXP_PER_LEVEL,
}));

/** Gelar berikutnya beserta sisa level dan EXP; null bila sudah tertinggi. */
export function nextTitle(exp: number) {
  const total = Math.max(exp, 0);
  const level = levelFor(total);
  const next = TITLE_LIST.find((t) => t.minLevel > level);
  return next ? { title: next.title, levels: next.minLevel - level, exp: next.minExp - total } : null;
}

/** `Developer` berasal dari flag database dan mengalahkan gelar level. */
export function titleFor(level: number, isDeveloper = false): string {
  if (isDeveloper) return "Developer";
  return TITLES.find(([min]) => level >= min)?.[1] ?? "Rakyat";
}

export type Title = (typeof TITLES)[number][1] | "Developer";
export type BadgeIcon =
  | "code" | "person" | "shield" | "flag" | "fleur" | "gem" | "swords" | "castle" | "sparkles" | "crown" | "imperial";
export type Badge = { title: Title; icon: BadgeIcon; background: string; border: string; glow: boolean };

const badge = (icon: BadgeIcon, background: string, border: string, glow = false) => ({ icon, background, border, glow });

/** Ikon dan warna tiap gelar. Ditulis utuh (bukan class Tailwind) agar tidak hilang saat build. */
const BADGES: Record<Title, Omit<Badge, "title">> = {
  Developer: badge("code", "#2563EB", "#38BDF8"),
  Rakyat: badge("person", "#334155", "#64748B"),
  Knight: badge("shield", "#475569", "#CBD5E1"),
  Baron: badge("flag", "#78350F", "#D97706"),
  Viscount: badge("fleur", "#065F46", "#34D399"),
  Count: badge("gem", "#115E59", "#2DD4BF"),
  Marquess: badge("swords", "#581C87", "#C084FC"),
  Duke: badge("castle", "#881337", "#FB7185"),
  Prince: badge("sparkles", "#9A3412", "#FB923C"),
  King: badge("crown", "#A16207", "#FACC15", true),
  Emperor: badge("imperial", "linear-gradient(135deg, #450A0A, #7F1D1D)", "#FDE047", true),
};

/** Data kosong atau level tidak sah jatuh ke `Rakyat`. */
export function badgeFor(level: number | null | undefined, isDeveloper?: boolean | null): Badge {
  const title = titleFor(level ?? 1, !!isDeveloper) as Title;
  return { title, ...BADGES[title] };
}

const WIB = 7 * 3_600_000;
const DAY = 86_400_000;

/** Tanggal kalender WIB sebagai [tahun, bulan 0-11, tanggal]. */
function wibDate(at: Date) {
  const d = new Date(at.getTime() + WIB);
  return [d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()] as const;
}

export function joinedDate(createdAt: string | Date): string {
  return new Intl.DateTimeFormat("id-ID", { day: "numeric", month: "short", year: "numeric", timeZone: "Asia/Jakarta" })
    .format(new Date(createdAt));
}

export function accountAge(createdAt: string | Date, now: Date = new Date()): string {
  const [y1, m1, d1] = wibDate(new Date(createdAt));
  const [y2, m2, d2] = wibDate(now);
  const days = Math.round((Date.UTC(y2, m2, d2) - Date.UTC(y1, m1, d1)) / DAY);
  if (days <= 0) return "Baru bergabung";
  // Bulan penuh; 31 Jan ke 28 Feb dihitung satu bulan.
  const lastDay = new Date(Date.UTC(y2, m2 + 1, 0)).getUTCDate();
  const months = (y2 - y1) * 12 + (m2 - m1) - (d2 < Math.min(d1, lastDay) ? 1 : 0);
  if (months < 1) return `${days} hari`;
  if (months < 12) return `${months} bulan`;
  const years = Math.floor(months / 12);
  return months % 12 ? `${years} thn ${months % 12} bln` : `${years} thn`;
}

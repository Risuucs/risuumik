/** Teks moderasi murni (tanpa Supabase) agar bisa diuji. */

/** Pilihan durasi blokir dalam jam; null = permanen. */
export const BAN_DURATIONS: [string, number | null][] = [
  ["1 Jam", 1], ["24 Jam", 24], ["7 Hari", 168], ["30 Hari", 720], ["Permanen", null],
];

export const dateTime = (iso: string) =>
  `${new Intl.DateTimeFormat("id-ID", { dateStyle: "medium", timeStyle: "short", timeZone: "Asia/Jakarta" }).format(new Date(iso))} WIB`;

/** Status blokir akun sendiri. `until` null = permanen, undefined = detail gagal diambil. */
export type Ban = { until: string | null | undefined; reason: string | null };

export const isBanExpired = (until: Ban["until"], now = Date.now()) => !!until && Date.parse(until) <= now;

/** Sisa waktu blokir, dibulatkan ke atas per menit: paling banyak dua satuan. */
export function formatRemainingBan(until: string | null, now = Date.now()) {
  if (!until) return "Permanen";
  const minutes = Math.ceil((Date.parse(until) - now) / 60_000);
  if (minutes <= 0) return "Sudah berakhir";
  if (minutes < 60) return `Sisa ${minutes} menit`;
  const [big, bigUnit, small, smallUnit] = minutes < 1440
    ? [Math.floor(minutes / 60), "jam", minutes % 60, "menit"]
    : [Math.floor(minutes / 1440), "hari", Math.floor((minutes % 1440) / 60), "jam"];
  return `Sisa ${big} ${bigUnit}${small ? ` ${small} ${smallUnit}` : ""}`;
}

export const banDuration = (hours: number | null) =>
  BAN_DURATIONS.find(([, h]) => h === hours)?.[0] ?? `${hours} jam`;

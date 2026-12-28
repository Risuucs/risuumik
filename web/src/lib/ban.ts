/** Teks moderasi murni (tanpa Supabase) agar bisa diuji. */

/** Pilihan durasi blokir dalam jam; null = permanen. */
export const BAN_DURATIONS: [string, number | null][] = [
  ["1 Jam", 1], ["24 Jam", 24], ["7 Hari", 168], ["30 Hari", 720], ["Permanen", null],
];

export const dateTime = (iso: string) =>
  `${new Intl.DateTimeFormat("id-ID", { dateStyle: "medium", timeStyle: "short", timeZone: "Asia/Jakarta" }).format(new Date(iso))} WIB`;

export const banText = (until: string | null | undefined) =>
  until
    ? `Akunmu diblokir dari mengirim pesan, komentar, dan ulasan sampai ${dateTime(until)}.`
    : "Akunmu diblokir dari mengirim pesan, komentar, dan ulasan.";

export const banDuration = (hours: number | null) =>
  BAN_DURATIONS.find(([, h]) => h === hours)?.[0] ?? `${hours} jam`;

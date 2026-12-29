/** Aturan popup Pengumuman. Naikkan versi kunci bila isinya berganti agar tampil lagi. */
export const DISMISSED_KEY = "risuumik_announcement_dismissed_v1";

/** Halaman yang tidak boleh terhalang: reader, panel admin, callback auth. */
const EXCLUDED = ["/baca", "/admin", "/auth"];

export const isExcluded = (pathname: string) =>
  EXCLUDED.some((path) => pathname === path || pathname.startsWith(`${path}/`));

/** Penyimpanan bisa ditolak (incognito, WebView); popup tetap jalan tanpa error. */
export function wasDismissed(storage: () => Storage) {
  try {
    return storage().getItem(DISMISSED_KEY) === "1";
  } catch {
    return false;
  }
}

export function rememberDismissed(storage: () => Storage) {
  try {
    storage().setItem(DISMISSED_KEY, "1");
  } catch {
    // tanpa penyimpanan, popup hanya tertutup sampai halaman dimuat ulang
  }
}

/** `/komunitas` tanpa `tab` yang dikenal menampilkan Statistik & Ulasan. */
export function isReviewTab(pathname: string, search: string) {
  const tab = new URLSearchParams(search).get("tab");
  return pathname === "/komunitas" && tab !== "obrolan" && tab !== "member";
}

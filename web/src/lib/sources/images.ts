// Allowlist gambar untuk /api/img. Tambah host baru hanya untuk sumber resmi atau milik sendiri.

const PATH = /\/(covers|data|data-saver)\/[^?#]+\.(jpe?g|png|gif|webp)$/i;

/** URL yang boleh diambil server, atau null. */
export function allowedImage(raw: string): URL | null {
  if (raw.length > 500) return null;
  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    return null;
  }
  if (url.protocol !== "https:" || url.username || url.password || url.search || url.hash) return null;
  if (!PATH.test(url.pathname)) return null;
  const host = url.hostname;
  if (host === "uploads.mangadex.org") return url.port ? null : url;
  // Node MangaDex@Home; boleh memakai port tidak standar.
  if (host.endsWith(".mangadex.network")) return !url.port || Number(url.port) >= 1024 ? url : null;
  return null;
}

export const proxied = (url: string) => `/api/img?url=${encodeURIComponent(url)}`;

export const KOMGA_ID = /^[0-9A-Za-z_-]{1,64}$/;
const KOMGA_PATH = /^(?:(series|books)\/([0-9A-Za-z_-]{1,64})\/thumbnail|books\/([0-9A-Za-z_-]{1,64})\/pages\/(\d{1,5})(\/jpeg)?)$/;

/**
 * Gambar Komga dirujuk dengan path pendek; host-nya selalu dari env server,
 * sehingga alamat server tidak terlihat pengunjung dan tidak bisa diganti lewat query.
 */
export const komgaImage = (path: string) => `/api/img?komga=${path}`;

/** Path API Komga yang boleh diambil proxy, atau null. */
export function komgaUpstream(path: string): string | null {
  const m = KOMGA_PATH.exec(path);
  if (!m) return null;
  if (m[1]) return `/api/v1/${m[1]}/${m[2]}/thumbnail`;
  return `/api/v1/books/${m[3]}/pages/${m[4]}${m[5] ? "?convert=jpeg" : ""}`;
}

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

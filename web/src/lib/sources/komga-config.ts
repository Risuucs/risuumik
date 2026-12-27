// Konfigurasi Komga dari env server. Tanpa impor agar mudah diuji.

export interface KomgaConfig {
  /** URL dasar tanpa garis miring di ujung, boleh ber-subpath. */
  base: string;
  apiKey: string;
}

/** Alamat lokal atau privat (literal). Mencegah server diarahkan ke jaringan internal. */
export function isPrivateHost(hostname: string): boolean {
  const host = hostname.toLowerCase().replace(/\.$/, "");
  if (/(^|\.)(localhost|local|internal)$/.test(host)) return true;
  if (host.startsWith("[")) return /^\[(::|fc|fd|fe[89ab])/.test(host);
  const ip = /^(\d+)\.(\d+)\.(\d+)\.(\d+)$/.exec(host);
  if (!ip) return false;
  const a = Number(ip[1]);
  const b = Number(ip[2]);
  return (
    a === 0 || a === 10 || a === 127 || a >= 224 ||
    (a === 100 && b >= 64 && b <= 127) ||
    (a === 169 && b === 254) ||
    (a === 172 && b >= 16 && b <= 31) ||
    (a === 192 && b === 168) ||
    (a === 198 && (b === 18 || b === 19))
  );
}

/** null = sumber tidak aktif (env kosong atau tidak sah). */
export function komgaConfig(env: Record<string, string | undefined>): KomgaConfig | null {
  const raw = env.KOMGA_URL?.trim();
  const apiKey = env.KOMGA_API_KEY?.trim();
  if (!raw || !apiKey) return null;
  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    return null;
  }
  if (!["https:", "http:"].includes(url.protocol) || url.username || url.password || url.search || url.hash) return null;
  if (isPrivateHost(url.hostname)) return null;
  return { base: url.origin + url.pathname.replace(/\/+$/, ""), apiKey };
}

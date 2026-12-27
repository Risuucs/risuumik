const FALLBACK = "https://risuumik.vercel.app";

/** Asal situs dari `NEXT_PUBLIC_SITE_URL`, tanpa garis miring di ujung. Nilai tidak sah memakai cadangan. */
export function siteUrl(raw: string | undefined = process.env.NEXT_PUBLIC_SITE_URL): string {
  const value = raw?.trim();
  if (!value) return FALLBACK;
  try {
    const url = new URL(/^[a-z][a-z0-9+.-]*:\/\//i.test(value) ? value : `https://${value}`);
    return url.protocol === "https:" || url.protocol === "http:" ? url.origin : FALLBACK;
  } catch {
    return FALLBACK;
  }
}

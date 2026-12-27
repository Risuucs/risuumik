/** Hanya path di situs sendiri; selain itu ke Home. Mencegah open redirect. */
export function safeNext(next: unknown): string {
  return typeof next === "string" && /^\/(?![/\\])[^\\\x00-\x1f]*$/.test(next) ? next : "/";
}

export const loginHref = (next: string) => `/masuk?next=${encodeURIComponent(next)}`;

import { after } from "next/server";
import { allowedImage, komgaUpstream } from "@/lib/sources/images";
import { komgaConfig } from "@/lib/sources/komga-config";
import { USER_AGENT } from "@/lib/sources/mangadex";

const MAX_BYTES = 15 * 1024 * 1024;
const TYPES = ["image/jpeg", "image/png", "image/gif", "image/webp"];

const fail = (status: number) => new Response(null, { status, headers: { "Cache-Control": "no-store" } });

/** MangaDex meminta hasil muat dari node MangaDex@Home dilaporkan. */
async function report(url: URL, success: boolean, bytes: number, duration: number, cached: boolean) {
  if (!url.hostname.endsWith(".mangadex.network")) return;
  try {
    await fetch("https://api.mangadex.network/report", {
      method: "POST",
      headers: { "Content-Type": "application/json", "User-Agent": USER_AGENT },
      body: JSON.stringify({ url: url.href, success, bytes, duration, cached }),
      signal: AbortSignal.timeout(5000),
    });
  } catch {
    // Laporan boleh gagal.
  }
}

export async function GET(req: Request) {
  // Situs lain tidak boleh menumpang proxy ini.
  if (req.headers.get("sec-fetch-site") === "cross-site") return fail(403);
  const params = new URL(req.url).searchParams;
  const headers: Record<string, string> = { "User-Agent": USER_AGENT };
  // Nama file MangaDex berubah bila isinya berubah; isi server sendiri bisa berganti.
  let maxAge = "public, max-age=31536000, s-maxage=31536000, immutable";
  let url: URL | null;
  const path = params.get("komga");
  if (path === null) url = allowedImage(params.get("url") ?? "");
  else {
    const komga = komgaConfig(process.env);
    if (!komga) return fail(404);
    const upstream = komgaUpstream(path);
    url = upstream ? new URL(komga.base + upstream) : null;
    headers["X-API-Key"] = komga.apiKey;
    maxAge = "public, max-age=3600, s-maxage=3600";
  }
  if (!url) return fail(400);

  const started = Date.now();
  let cached = false;
  let body: ArrayBuffer;
  let type: string;
  try {
    // redirect "error": tujuan redirect tidak lolos allowlist, jadi ditolak.
    const res = await fetch(url, {
      headers,
      redirect: "error",
      cache: "no-store",
      signal: AbortSignal.timeout(20_000),
    });
    cached = res.headers.get("x-cache")?.startsWith("HIT") ?? false;
    type = res.headers.get("content-type")?.split(";")[0].trim().toLowerCase() ?? "";
    if (!res.ok || !TYPES.includes(type) || Number(res.headers.get("content-length") ?? 0) > MAX_BYTES || !res.body)
      throw new Error("ditolak");
    const chunks: Uint8Array[] = [];
    let size = 0;
    for await (const chunk of res.body as unknown as AsyncIterable<Uint8Array>) {
      size += chunk.length;
      if (size > MAX_BYTES) throw new Error("terlalu besar");
      chunks.push(chunk);
    }
    body = await new Blob(chunks as BlobPart[]).arrayBuffer();
  } catch {
    after(() => report(url, false, 0, Date.now() - started, cached));
    return fail(502);
  }

  const duration = Date.now() - started;
  after(() => report(url, true, body.byteLength, duration, cached));
  // Dikirim sebagai stream: respons Vercel Function yang tidak di-stream dibatasi 4,5 MB.
  return new Response(new Blob([body]).stream(), {
    headers: {
      "Content-Type": type,
      "Content-Length": String(body.byteLength),
      "Cache-Control": maxAge,
      "X-Content-Type-Options": "nosniff",
      "Content-Security-Policy": "default-src 'none'",
    },
  });
}

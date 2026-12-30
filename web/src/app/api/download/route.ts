import { admin, allowed } from "@/lib/server";

const columns = { arm64: "apk_arm64_url", arm32: "apk_arm32_url", universal: "apk_universal_url" } as const;

export async function GET(req: Request) {
  const arch = new URL(req.url).searchParams.get("arch") ?? "";
  if (!Object.hasOwn(columns, arch)) return new Response("Arsitektur tidak dikenal", { status: 400 });

  const db = admin();
  const { data } = await db.from("app_releases").select("*").eq("is_latest", true).maybeSingle();
  const url: unknown = data?.[columns[arch as keyof typeof columns]];
  const repo = process.env.GITHUB_RELEASES_REPO || "Risuucs/risuumik";
  if (typeof url !== "string" || !url.startsWith(`https://github.com/${repo}/releases/`))
    return new Response("APK belum tersedia", { status: 404 });

  // kena batas: tetap bisa unduh, hanya tidak dihitung
  if (await allowed(req, `download:${arch}`, 2, 3600)) await db.rpc("increment_download_count");
  return new Response(null, {
    status: 302,
    headers: {
      Location: url,
      "Cache-Control": "no-store, max-age=0",
    },
  });
}

import "server-only";
import { createHmac } from "node:crypto";
import { createClient } from "@supabase/supabase-js";

export function admin() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.SUPABASE_SECRET_KEY;
  if (!url || !key) throw new Error("Env Supabase server belum diisi");
  return createClient(url, key, { auth: { persistSession: false } });
}

export async function allowed(req: Request, bucket: string, max: number, seconds: number) {
  const ip = req.headers.get("x-real-ip") ?? req.headers.get("x-forwarded-for")?.split(",")[0].trim() ?? "unknown";
  const salt = process.env.RATE_LIMIT_SALT || process.env.SUPABASE_SECRET_KEY!;
  const hash = createHmac("sha256", salt).update(ip).digest("hex");
  const { data, error } = await admin().rpc("check_rate_limit", {
    p_bucket: bucket, p_key: hash, p_max: max, p_window: seconds,
  });
  return !error && data === true;
}

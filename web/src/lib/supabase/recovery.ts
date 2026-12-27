"use client";
import { createClient } from "@supabase/supabase-js";

/**
 * Klien khusus pemulihan kata sandi. Sesinya hanya di memori: tidak menulis
 * cookie, tidak mengganti sesi yang ada, dan hilang saat halaman dimuat ulang,
 * sehingga langkah sandi baru tidak bisa dibuka tanpa verifikasi OTP.
 */
export function recoveryClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;
  return url && key
    ? createClient(url, key, {
        auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false, storageKey: "risuumik-pemulihan" },
      })
    : null;
}

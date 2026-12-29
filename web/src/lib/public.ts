import { createClient } from "@supabase/supabase-js";

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

export const db = url && key ? createClient(url, key, { auth: { persistSession: false } }) : null;

export type Stats = { total_downloads: number; average_rating: number | null; review_count: number };
export type Review = {
  id: string; name: string; username: string | null; avatar_url: string | null; tag_code?: string | null; handle?: string | null;
  rating: number; comment: string | null; verified: boolean; created_at: string;
  /** `null` untuk ulasan tamu; belum ada sebelum migrasi 0014 dijalankan. */
  level?: number | null; is_developer?: boolean | null;
};

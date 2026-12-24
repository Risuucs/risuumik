import { createClient } from "@supabase/supabase-js";

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

export const db = url && key ? createClient(url, key, { auth: { persistSession: false } }) : null;

export type Stats = { total_downloads: number; average_rating: number | null; review_count: number };
export type Review = { id: string; reviewer_name: string; rating: number; comment: string | null };

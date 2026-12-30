import type { SupabaseClient } from "@supabase/supabase-js";

/** Shared types, constants, and RPC helpers for Komunitas (K2–K4). */

export const ANNOUNCEMENT_EMOJIS = ["👍", "❤️", "🔥", "😂", "😮", "🎉"] as const;
export type AnnouncementEmoji = (typeof ANNOUNCEMENT_EMOJIS)[number];

export const LEADERBOARD_INITIAL_LIMIT = 15;
export const LEADERBOARD_PAGE_SIZE = 12;
export const CHAT_SLOW_MODE_SECONDS = 10;

export interface LeaderboardEntry {
  rank: number;
  user_id: string;
  username: string;
  handle: string;
  tag_code: string;
  avatar_url: string | null;
  level: number;
  exp: number;
  is_developer: boolean;
}

export interface CommunityAnnouncement {
  id: string;
  author_id: string;
  title: string;
  content: string;
  image_url: string | null;
  is_pinned: boolean;
  created_at: string;
  updated_at: string;
}

export interface AnnouncementReactionRow {
  announcement_id: string;
  user_id: string;
  emoji: AnnouncementEmoji;
}

export interface ReactionToggleResult {
  active: boolean;
  count: number;
}

export function formatExp(exp: number): string {
  const safe = Math.max(0, Math.trunc(Number.isFinite(exp) ? exp : 0));
  return new Intl.NumberFormat("id-ID").format(safe);
}

export function normalizeLeaderboardEntry(raw: Record<string, unknown>): LeaderboardEntry {
  return {
    rank: Number(raw.rank ?? 0),
    user_id: String(raw.user_id ?? ""),
    username: String(raw.username ?? "Pembaca"),
    handle: String(raw.handle ?? ""),
    tag_code: String(raw.tag_code ?? ""),
    avatar_url: typeof raw.avatar_url === "string" ? raw.avatar_url : null,
    level: Number(raw.level ?? 1),
    exp: Number(raw.exp ?? 0),
    is_developer: Boolean(raw.is_developer),
  };
}

export async function fetchExpLeaderboard(
  client: SupabaseClient,
  options: { limit?: number; offset?: number; includeDev?: boolean } = {},
): Promise<{ data: LeaderboardEntry[]; error: string | null }> {
  const limit = Math.min(Math.max(Math.trunc(options.limit ?? LEADERBOARD_INITIAL_LIMIT), 1), 50);
  const offset = Math.max(Math.trunc(options.offset ?? 0), 0);
  const includeDev = Boolean(options.includeDev);
  const { data, error } = await client.rpc("get_exp_leaderboard", {
    p_limit: limit,
    p_offset: offset,
    p_include_dev: includeDev,
  });
  if (error) return { data: [], error: error.message };
  const rows = Array.isArray(data) ? data : [];
  return {
    data: rows.map((row) => normalizeLeaderboardEntry(row as Record<string, unknown>)),
    error: null,
  };
}

export async function fetchMyLeaderboardRank(
  client: SupabaseClient,
  includeDev = false,
): Promise<{ data: LeaderboardEntry | null; error: string | null }> {
  const { data, error } = await client.rpc("get_my_leaderboard_rank", {
    p_include_dev: Boolean(includeDev),
  });
  if (error) return { data: null, error: error.message };
  const rows = Array.isArray(data) ? data : [];
  if (!rows.length) return { data: null, error: null };
  return {
    data: normalizeLeaderboardEntry(rows[0] as Record<string, unknown>),
    error: null,
  };
}

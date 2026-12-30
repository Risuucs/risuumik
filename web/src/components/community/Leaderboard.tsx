"use client";
import { useEffect, useState } from "react";
import Link from "next/link";
import { Trophy } from "lucide-react";
import { TitleBadge } from "@/components/TitleBadge";
import { UserAvatar } from "@/components/UserAvatar";
import {
  fetchExpLeaderboard,
  fetchMyLeaderboardRank,
  formatExp,
  LEADERBOARD_INITIAL_LIMIT,
  LEADERBOARD_PAGE_SIZE,
  type LeaderboardEntry,
} from "@/lib/community";
import { handleTag } from "@/lib/identity";
import { profileHref } from "@/lib/social";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

interface Props {
  initialEntries?: LeaderboardEntry[];
  initialHasMore?: boolean;
  initialError?: boolean;
}

const PODIUM_STYLES: Record<number, { border: string; badge: string; height: string; label: string }> = {
  1: {
    border: "border-[#FACC15]/70 bg-gradient-to-b from-[#A16207]/25 to-card shadow-[0_0_18px_rgba(250,204,21,0.18)]",
    badge: "bg-[#FACC15] text-[#0B0F17]",
    height: "pt-5 pb-4",
    label: "#1",
  },
  2: {
    border: "border-[#CBD5E1]/55 bg-gradient-to-b from-[#475569]/25 to-card",
    badge: "bg-[#CBD5E1] text-[#0B0F17]",
    height: "pt-4 pb-3 md:mt-5",
    label: "#2",
  },
  3: {
    border: "border-[#D97706]/55 bg-gradient-to-b from-[#78350F]/25 to-card",
    badge: "bg-[#D97706] text-white",
    height: "pt-4 pb-3 md:mt-8",
    label: "#3",
  },
};

function PodiumCard({ entry, isMe }: { entry: LeaderboardEntry; isMe: boolean }) {
  const style = PODIUM_STYLES[entry.rank] ?? PODIUM_STYLES[3];
  const href = profileHref(entry.tag_code) ?? "#";
  const avatarSize = entry.rank === 1 ? 64 : 52;
  return (
    <Link
      href={href}
      className={`flex min-w-0 flex-col items-center rounded-2xl border px-2 text-center transition hover:brightness-110 sm:px-3 ${style.border} ${style.height} ${isMe ? "ring-2 ring-cyan/70" : ""}`}
    >
      <span className={`mb-2 inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-extrabold ${style.badge}`}>
        {entry.rank === 1 && <Trophy size={12} aria-hidden />}
        {style.label}
      </span>
      <UserAvatar name={entry.username} url={entry.avatar_url} size={avatarSize} />
      <b className="mt-2 line-clamp-1 w-full text-sm font-bold leading-snug">{entry.username}</b>
      <span className="line-clamp-1 w-full text-[11px] text-mute">{handleTag(entry.handle, entry.tag_code)}</span>
      <div className="mt-1.5">
        <TitleBadge size="sm" level={entry.level} developer={entry.is_developer} />
      </div>
      <div className="mt-2 flex flex-col items-center">
        <span className="text-xs font-semibold text-cyan">Lv. {entry.level}</span>
        <span className="text-[11px] text-mute">{formatExp(entry.exp)} EXP</span>
      </div>
    </Link>
  );
}

export function Leaderboard({ initialEntries = [], initialHasMore = false, initialError = false }: Props) {
  const user = useUser();
  const [entries, setEntries] = useState<LeaderboardEntry[]>(initialEntries);
  const [hasMore, setHasMore] = useState(initialHasMore);
  const [loading, setLoading] = useState(initialEntries.length === 0 && !initialError);
  const [loadingMore, setLoadingMore] = useState(false);
  const [failed, setFailed] = useState(initialError);
  const [myRank, setMyRank] = useState<LeaderboardEntry | null>(null);

  useEffect(() => {
    setEntries(initialEntries);
    setHasMore(initialHasMore);
    setFailed(initialError);
    setLoading(false);
  }, [initialEntries, initialHasMore, initialError]);

  // Fallback load di client jika SSR tidak membawa data (mis. dev lokal tanpa DB di SSR).
  useEffect(() => {
    if (initialEntries.length > 0 || initialError) return;
    const client = supabase();
    if (!client) {
      setLoading(false);
      return;
    }
    let active = true;
    setLoading(true);
    fetchExpLeaderboard(client, { limit: LEADERBOARD_INITIAL_LIMIT, offset: 0, includeDev: false })
      .then((res) => {
        if (!active) return;
        if (res.error) {
          setFailed(true);
        } else {
          setEntries(res.data);
          setHasMore(res.data.length === LEADERBOARD_INITIAL_LIMIT);
        }
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [initialEntries.length, initialError]);

  useEffect(() => {
    if (!user) {
      setMyRank(null);
      return;
    }
    const client = supabase();
    if (!client) return;
    let active = true;
    fetchMyLeaderboardRank(client, false).then((res) => {
      if (!active) return;
      if (!res.error) setMyRank(res.data);
    });
    return () => {
      active = false;
    };
  }, [user]);

  async function loadMore() {
    const client = supabase();
    if (!client || loadingMore) return;
    setLoadingMore(true);
    setFailed(false);
    const res = await fetchExpLeaderboard(client, {
      limit: LEADERBOARD_PAGE_SIZE,
      offset: entries.length,
      includeDev: false,
    });
    setLoadingMore(false);
    if (res.error) {
      setFailed(true);
      return;
    }
    setEntries((prev) => {
      const seen = new Set(prev.map((e) => e.user_id));
      return [...prev, ...res.data.filter((e) => !seen.has(e.user_id))];
    });
    setHasMore(res.data.length === LEADERBOARD_PAGE_SIZE);
  }

  const top3 = entries.slice(0, 3);
  const rank1 = top3.find((e) => e.rank === 1) ?? top3[0];
  const rank2 = top3.find((e) => e.rank === 2) ?? top3[1];
  const rank3 = top3.find((e) => e.rank === 3) ?? top3[2];
  const rest = entries.slice(3);

  return (
    <section className="mx-auto max-w-2xl space-y-5 pb-20">
      <div className="flex items-center justify-between gap-2">
        <div>
          <h2 className="font-head text-lg font-extrabold">Top EXP Sepanjang Masa</h2>
          <p className="text-xs text-mute">Peringkat pembaca berdasarkan total EXP. Akun Developer tidak memakan podium.</p>
        </div>
      </div>

      {loading ? (
        <p role="status" className="py-10 text-center text-sm text-mute">Memuat leaderboard...</p>
      ) : failed && entries.length === 0 ? (
        <p role="alert" className="rounded-2xl border border-line bg-card p-6 text-center text-sm text-mute">
          Gagal memuat leaderboard. Periksa koneksi lalu muat ulang halaman.
        </p>
      ) : entries.length === 0 ? (
        <p role="status" className="rounded-2xl border border-line bg-card p-6 text-center text-sm text-mute">
          Belum ada data peringkat member.
        </p>
      ) : (
        <>
          <div className="grid grid-cols-3 items-end gap-2 sm:gap-3">
            {rank2 ? <PodiumCard entry={rank2} isMe={user?.id === rank2.user_id} /> : <div aria-hidden />}
            {rank1 ? <PodiumCard entry={rank1} isMe={user?.id === rank1.user_id} /> : <div aria-hidden />}
            {rank3 ? <PodiumCard entry={rank3} isMe={user?.id === rank3.user_id} /> : <div aria-hidden />}
          </div>

          {rest.length > 0 && (
            <ul className="space-y-2">
              {rest.map((entry) => {
                const isMe = user?.id === entry.user_id;
                const href = profileHref(entry.tag_code) ?? "#";
                return (
                  <li key={entry.user_id}>
                    <Link
                      href={href}
                      className={`flex items-center gap-3 rounded-2xl border bg-card p-3 transition hover:bg-lift ${isMe ? "border-cyan/60 ring-1 ring-cyan/40" : "border-line"}`}
                    >
                      <span className="w-8 shrink-0 text-center text-sm font-extrabold text-mute">#{entry.rank}</span>
                      <UserAvatar name={entry.username} url={entry.avatar_url} size={40} />
                      <div className="min-w-0 flex-1">
                        <div className="flex flex-wrap items-center gap-1.5">
                          <b className="truncate text-sm font-bold leading-snug">{entry.username}</b>
                          <TitleBadge size="sm" level={entry.level} developer={entry.is_developer} />
                        </div>
                        <span className="block truncate text-xs text-mute">{handleTag(entry.handle, entry.tag_code)}</span>
                      </div>
                      <div className="shrink-0 text-right">
                        <span className="block text-sm font-bold text-cyan">Lv. {entry.level}</span>
                        <span className="block text-[11px] text-mute">{formatExp(entry.exp)} EXP</span>
                      </div>
                    </Link>
                  </li>
                );
              })}
            </ul>
          )}

          {failed && (
            <p role="alert" className="text-center text-xs text-mute">Gagal memuat halaman berikutnya.</p>
          )}

          {hasMore && (
            <div className="flex justify-center pt-1">
              <button
                type="button"
                onClick={loadMore}
                disabled={loadingMore}
                className="min-h-11 rounded-xl border border-line bg-card px-5 text-sm font-bold transition hover:bg-lift disabled:opacity-60"
              >
                {loadingMore ? "Memuat..." : `Muat ${LEADERBOARD_PAGE_SIZE} lagi`}
              </button>
            </div>
          )}
        </>
      )}

      {user && myRank && (
        <div
          aria-label="Posisi saya di leaderboard"
          className="sticky bottom-20 z-10 flex items-center gap-3 rounded-2xl border border-cyan/50 bg-card/95 p-3 shadow-lg backdrop-blur-md md:bottom-4"
        >
          <span className="rounded-md bg-blue px-2 py-0.5 text-[10px] font-extrabold uppercase tracking-wide text-white">
            KAMU
          </span>
          <span className="w-8 shrink-0 text-center text-sm font-extrabold text-cyan">#{myRank.rank}</span>
          <UserAvatar name={myRank.username} url={myRank.avatar_url} size={36} />
          <div className="min-w-0 flex-1">
            <b className="block truncate text-sm font-bold leading-snug">{myRank.username}</b>
            <span className="block truncate text-xs text-mute">{handleTag(myRank.handle, myRank.tag_code)}</span>
          </div>
          <div className="shrink-0 text-right">
            <span className="block text-sm font-bold text-cyan">Lv. {myRank.level}</span>
            <span className="block text-[11px] text-mute">{formatExp(myRank.exp)} EXP</span>
          </div>
        </div>
      )}
    </section>
  );
}

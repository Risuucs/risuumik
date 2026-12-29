"use client";
import { useEffect, useState } from "react";
import { followState } from "@/lib/social";
import { supabase } from "@/lib/supabase/client";

/** Hanya untuk yang sudah masuk, dan tidak untuk diri sendiri. */
export function FollowButton({ viewerId, userId, name, iFollow, followsMe, onChange }: {
  viewerId: string | null | undefined;
  userId: string;
  name: string;
  iFollow: boolean;
  followsMe: boolean;
  onChange?: () => void;
}) {
  const [following, setFollowing] = useState(iFollow);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  useEffect(() => setFollowing(iFollow), [iFollow]);
  if (!viewerId || viewerId === userId) return null;
  const state = followState(following, followsMe);

  async function toggle() {
    const sb = supabase();
    if (!sb) return;
    if (following && followsMe && !window.confirm(`Hapus ${name} dari teman?`)) return;
    setBusy(true);
    setError("");
    const res = following
      ? await sb.from("user_follows").delete().eq("follower_id", viewerId!).eq("following_id", userId)
      : await sb.from("user_follows").insert({ follower_id: viewerId, following_id: userId });
    // 23505: sudah diikuti dari tab atau perangkat lain.
    if (res.error && res.error.code !== "23505") {
      setError(res.error.message.includes("ikuti_terlalu_sering") ? "Terlalu sering. Coba lagi nanti." : "Gagal. Coba lagi.");
    } else {
      setFollowing(!following);
      onChange?.();
    }
    setBusy(false);
  }

  return (
    <div className="shrink-0 text-right">
      <button type="button" onClick={toggle} disabled={busy} aria-pressed={following} aria-label={`${state.label}: ${name}`}
        className={`min-h-10 rounded-full border px-4 text-sm font-bold disabled:opacity-60 ${state.primary ? "border-blue bg-blue text-white" : "border-line bg-lift text-ink"}`}>
        {state.label}
      </button>
      <p role="alert" className="mt-1 max-w-32 text-xs text-[#F43F5E] empty:hidden">{error}</p>
    </div>
  );
}

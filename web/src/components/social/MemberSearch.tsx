"use client";
import { useEffect, useRef, useState } from "react";
import { MemberList } from "./MemberList";
import type { Member } from "@/lib/social";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

const LIMIT = 20;

export function MemberSearch() {
  const user = useUser();
  const [query, setQuery] = useState("");
  const [found, setFound] = useState<Member[] | null>(null);
  const [failed, setFailed] = useState(false);
  const latest = useRef(0);
  const term = query.trim();

  useEffect(() => {
    // Balasan pencarian lama yang datang belakangan diabaikan.
    const turn = ++latest.current;
    setFailed(false);
    setFound(null);
    if (!term || user === undefined) return;
    const timer = setTimeout(async () => {
      const res = await supabase()?.rpc("search_members", { p_query: term, p_limit: LIMIT });
      if (turn !== latest.current) return;
      setFailed(!res || !!res.error);
      if (res?.data) setFound(res.data as Member[]);
    }, 300);
    return () => clearTimeout(timer);
  }, [term, user]);

  return (
    <section className="mx-auto max-w-xl space-y-3">
      <input type="search" value={query} onChange={(e) => setQuery(e.target.value)} maxLength={50}
        placeholder="Cari nama, @username, atau #nomor" aria-label="Cari member" autoCapitalize="none"
        className="min-h-11 w-full rounded-xl border border-line bg-card px-3" />
      {!term ? (
        <p className="text-sm text-mute">Ketik nama, @username, atau #nomor.</p>
      ) : failed ? (
        <p role="alert" className="text-sm text-mute">Pencarian gagal. Periksa koneksi.</p>
      ) : !found ? (
        <p role="status" className="text-sm text-mute">Mencari...</p>
      ) : !found.length ? (
        <p role="status" className="text-sm text-mute">Member tidak ditemukan.</p>
      ) : (
        <MemberList members={found} viewerId={user?.id} />
      )}
      {found?.length === LIMIT && <p className="text-xs text-dim">Hanya {LIMIT} hasil pertama. Persempit pencarian.</p>}
    </section>
  );
}

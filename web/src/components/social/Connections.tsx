"use client";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { MemberList } from "./MemberList";
import type { Member } from "@/lib/social";
import { supabase } from "@/lib/supabase/client";

const PAGE = 50;
type Kind = "followers" | "following" | "friends";

/** Tombol Ikuti profil ini, tiga angka sosial, dan daftarnya. */
export function Connections({ userId, viewerId, followers, following, friends }: {
  userId: string; viewerId: string | null; followers: number; following: number; friends: number;
}) {
  const router = useRouter();
  const [open, setOpen] = useState<Kind | null>(null);
  const [members, setMembers] = useState<Member[] | null>(null);
  const [more, setMore] = useState(false);
  const [failed, setFailed] = useState(false);
  const latest = useRef(0);
  const tabs: [Kind, string, number][] = [["followers", "Pengikut", followers], ["following", "Mengikuti", following], ["friends", "Teman", friends]];
  const total = tabs.find(([id]) => id === open)?.[2];

  async function load(kind: Kind, from: Member[]) {
    const turn = ++latest.current;
    const res = await supabase()?.rpc("list_connections", { p_user_id: userId, p_kind: kind, p_limit: PAGE, p_offset: from.length });
    if (turn !== latest.current) return;
    setFailed(!res || !!res.error);
    if (!res?.data) return;
    const rows = res.data as Member[];
    setMembers([...from, ...rows.filter((r) => !from.some((m) => m.id === r.id))]);
    setMore(rows.length === PAGE);
  }

  // Daftar dimuat ulang saat dibuka dan saat angkanya berubah.
  useEffect(() => {
    if (open) load(open, []);
  }, [open, total]);

  return (
    <>
      <div className="grid grid-cols-3 gap-2 text-center tabular-nums">
        {tabs.map(([id, label, count]) => (
          <button key={id} type="button" aria-expanded={open === id}
            onClick={() => { setMembers(null); setFailed(false); setOpen(open === id ? null : id); }}
            className={`press rounded-xl border px-1 py-2.5 ${open === id ? "border-blue bg-lift" : "border-line bg-card"}`}>
            <span className="block font-bold text-cyan">{count.toLocaleString("id-ID")}</span>
            <span className="block text-[11px] text-mute">{label}</span>
          </button>
        ))}
      </div>
      {open && (
        <div>
          {failed ? (
            <p role="alert" className="text-sm text-mute">Daftar gagal dimuat.</p>
          ) : !members ? (
            <p role="status" className="text-sm text-mute">Memuat daftar...</p>
          ) : !members.length ? (
            <p className="text-sm text-mute">Belum ada.</p>
          ) : (
            <MemberList members={members} viewerId={viewerId} onChange={() => router.refresh()} />
          )}
          {more && members && (
            <button type="button" onClick={() => load(open, members)} className="mt-2 w-full rounded-xl border border-line py-2.5 text-sm font-bold">
              Muat lagi
            </button>
          )}
        </div>
      )}
    </>
  );
}

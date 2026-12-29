"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import { BanDialog, ExpDialog } from "./Dialogs";
import { TitleBadge } from "@/components/TitleBadge";
import { UserAvatar } from "@/components/UserAvatar";
import { dateTime } from "@/lib/ban";
import { handleTag } from "@/lib/identity";
import { supabase } from "@/lib/supabase/client";

export interface AdminUser {
  id: string;
  username: string;
  handle: string;
  tag_code: string;
  avatar_url: string | null;
  exp: number;
  level: number;
  is_developer: boolean;
  is_banned: boolean;
  banned_until: string | null;
  ban_reason: string | null;
}

const LIMIT = 50;
const action = "rounded-xl border border-line bg-lift px-4 py-2 text-sm font-bold";

export function Users({ bannedOnly }: { bannedOnly: boolean }) {
  const [query, setQuery] = useState("");
  const [users, setUsers] = useState<AdminUser[] | null>(null);
  const [failed, setFailed] = useState(false);
  const [message, setMessage] = useState("");
  const [dialog, setDialog] = useState<{ kind: "exp" | "ban"; user: AdminUser } | null>(null);
  // Balasan pencarian lama yang datang belakangan diabaikan.
  const latest = useRef(0);

  const reload = useCallback(async () => {
    const turn = ++latest.current;
    const res = await supabase()?.rpc("admin_search_users", { p_query: query, p_limit: LIMIT, p_banned_only: bannedOnly });
    if (turn !== latest.current) return;
    setFailed(!res || !!res.error);
    if (res?.data) setUsers(res.data as AdminUser[]);
  }, [query, bannedOnly]);

  useEffect(() => {
    const timer = setTimeout(reload, query ? 300 : 0);
    return () => clearTimeout(timer);
  }, [reload, query]);

  function done(text: string) {
    setDialog(null);
    setMessage(text);
    reload();
  }

  async function unban(u: AdminUser) {
    if (!window.confirm(`Buka blokir ${u.username}?`)) return;
    const res = await supabase()!.rpc("admin_unban_user", { p_target_id: u.id });
    done(res.error ? `Gagal membuka blokir ${u.username}.` : `Blokir ${u.username} dibuka.`);
  }

  return (
    <div className="space-y-3">
      <input type="search" value={query} onChange={(e) => setQuery(e.target.value)} maxLength={40}
        placeholder="Cari nama, @username, atau #nomor" aria-label="Cari pengguna"
        className="w-full rounded-xl border border-line bg-card px-3 py-3" />
      <p role="status" className="text-sm text-cyan empty:hidden">{message}</p>
      {failed ? (
        <p className="text-mute">Daftar pengguna gagal dimuat.</p>
      ) : !users ? (
        <p className="text-mute">Memuat pengguna...</p>
      ) : !users.length ? (
        <p className="text-mute">{bannedOnly && !query ? "Tidak ada pengguna yang diblokir." : "Pengguna tidak ditemukan."}</p>
      ) : (
        <ul className="space-y-2">
          {users.map((u) => (
            <li key={u.id} className="panel !p-3">
              <div className="flex items-start gap-3">
                <UserAvatar name={u.username} url={u.avatar_url} />
                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
                    <b className="min-w-0 max-w-full break-words">{u.username}</b>
                    <TitleBadge size="sm" level={u.level} developer={u.is_developer} />
                  </div>
                  <p className="break-all text-xs text-mute">{handleTag(u.handle, u.tag_code)} · Level {u.level} · {u.exp.toLocaleString("id-ID")} EXP</p>
                  {u.is_banned && (
                    <p className="mt-1 break-words text-xs text-star">
                      Diblokir {u.banned_until ? `sampai ${dateTime(u.banned_until)}` : "permanen"}
                      {u.ban_reason && ` · ${u.ban_reason}`}
                    </p>
                  )}
                </div>
              </div>
              <div className="mt-3 flex flex-wrap gap-2">
                <button type="button" className={action} onClick={() => setDialog({ kind: "exp", user: u })}>Atur EXP</button>
                {u.is_banned && <button type="button" className={action} onClick={() => unban(u)}>Buka Blokir</button>}
                {!u.is_developer && (
                  <button type="button" className={action} onClick={() => setDialog({ kind: "ban", user: u })}>
                    {u.is_banned ? "Ubah Blokir" : "Blokir"}
                  </button>
                )}
              </div>
            </li>
          ))}
        </ul>
      )}
      {users?.length === LIMIT && <p className="text-xs text-dim">Hanya {LIMIT} hasil pertama. Persempit pencarian.</p>}
      {dialog?.kind === "exp" && <ExpDialog user={dialog.user} onClose={() => setDialog(null)} onDone={done} />}
      {dialog?.kind === "ban" && <BanDialog user={dialog.user} onClose={() => setDialog(null)} onDone={done} />}
    </div>
  );
}

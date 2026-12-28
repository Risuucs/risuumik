"use client";
import Link from "next/link";
import { useCallback, useEffect, useState } from "react";
import { Composer, MESSAGE_COLUMNS, MessageList, type Message } from "./Messages";
import { loginHref } from "@/lib/auth";
import { BanHint, BannedDialog } from "@/components/BanNotice";
import { adminDelete, useBan, useDeveloper } from "@/lib/moderation";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

/** Komentar tingkat seri (`chapter_number` kosong), sama dengan halaman detail di aplikasi. */
export function Comments({ comicKey }: { comicKey: string }) {
  const user = useUser();
  const [items, setItems] = useState<Message[] | null>(null);
  const [failed, setFailed] = useState(false);
  const developer = useDeveloper(user?.id);
  const { ban, alert, blocked, close } = useBan(user?.id);
  const drop = (id: unknown) => setItems((old) => old?.filter((m) => m.id !== id) ?? null);

  const reload = useCallback(async () => {
    const res = await supabase()?.from("chapter_comments").select(MESSAGE_COLUMNS)
      .eq("comic_key", comicKey).is("chapter_number", null).order("created_at", { ascending: false }).limit(50);
    setFailed(!res || !!res.error);
    if (res?.data) setItems(res.data as unknown as Message[]);
  }, [comicKey]);

  useEffect(() => {
    reload();
  }, [reload]);

  // Komentar yang dihapus (pemilik atau moderator) hilang dari layar orang lain.
  // Event DELETE tidak bisa difilter per komik; id yang tidak ada di daftar diabaikan.
  useEffect(() => {
    const sb = supabase();
    if (!sb) return;
    const channel = sb.channel(`web:chapter_comments:${comicKey}`)
      .on("postgres_changes", { event: "DELETE", schema: "public", table: "chapter_comments" }, (change) => drop(change.old.id))
      .subscribe();
    return () => {
      sb.removeChannel(channel);
    };
  }, [comicKey]);

  async function send(content: string) {
    const res = await supabase()!.from("chapter_comments").insert({ user_id: user!.id, comic_key: comicKey, content });
    if (res.error) return (await blocked(res.error)) ? "Komentar tidak terkirim." : "Komentar gagal dikirim.";
    await reload();
    return "";
  }
  async function remove(m: Message) {
    if (m.user_id === user!.id) await supabase()!.from("chapter_comments").delete().eq("id", m.id);
    else if (await adminDelete("comment", m.id)) drop(m.id);
    else return;
    reload();
  }

  return (
    <div>
      {failed ? (
        <p className="text-mute">Komentar gagal dimuat.</p>
      ) : !items ? (
        <p className="text-mute">Memuat komentar...</p>
      ) : !items.length ? (
        <p className="text-mute">Belum ada komentar.</p>
      ) : (
        <MessageList items={items} me={user?.id} moderator={developer} onDelete={remove} />
      )}
      {user ? (
        <>
          <BanHint ban={ban} />
          <Composer max={1000} placeholder="Tulis komentar..." onSend={send} />
        </>
      ) : (
        user === null && <Link href={loginHref(`/komik/${comicKey}`)} className="mt-3 inline-block font-bold text-cyan">Masuk untuk berkomentar</Link>
      )}
      {alert && <BannedDialog ban={alert} onClose={close} />}
    </div>
  );
}

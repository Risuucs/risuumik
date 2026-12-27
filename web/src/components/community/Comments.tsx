"use client";
import Link from "next/link";
import { useCallback, useEffect, useState } from "react";
import { Composer, MESSAGE_COLUMNS, MessageList, type Message } from "./Messages";
import { loginHref } from "@/lib/auth";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

/** Komentar tingkat seri (`chapter_number` kosong), sama dengan halaman detail di aplikasi. */
export function Comments({ comicKey }: { comicKey: string }) {
  const user = useUser();
  const [items, setItems] = useState<Message[] | null>(null);
  const [failed, setFailed] = useState(false);

  const reload = useCallback(async () => {
    const res = await supabase()?.from("chapter_comments").select(MESSAGE_COLUMNS)
      .eq("comic_key", comicKey).is("chapter_number", null).order("created_at", { ascending: false }).limit(50);
    setFailed(!res || !!res.error);
    if (res?.data) setItems(res.data as unknown as Message[]);
  }, [comicKey]);

  useEffect(() => {
    reload();
  }, [reload]);

  async function send(content: string) {
    const res = await supabase()!.from("chapter_comments").insert({ user_id: user!.id, comic_key: comicKey, content });
    if (res.error) return "Komentar gagal dikirim.";
    await reload();
    return "";
  }
  async function remove(id: string) {
    await supabase()!.from("chapter_comments").delete().eq("id", id);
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
        <MessageList items={items} me={user?.id} onDelete={remove} />
      )}
      {user ? (
        <Composer max={1000} placeholder="Tulis komentar..." onSend={send} />
      ) : (
        user === null && <Link href={loginHref(`/komik/${comicKey}`)} className="mt-3 inline-block font-bold text-cyan">Masuk untuk berkomentar</Link>
      )}
    </div>
  );
}

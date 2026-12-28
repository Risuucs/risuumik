"use client";
import { useCallback, useEffect, useState } from "react";
import { Composer, MESSAGE_COLUMNS, MessageList, type Message } from "./Messages";
import { Guest } from "@/components/auth/Guest";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

const limits: [string, string][] = [
  ["chat_terlalu_cepat", "Tunggu 3 detik sebelum mengirim lagi."],
  ["chat_batas_menit", "Terlalu banyak pesan. Tunggu sebentar."],
];

/** Obrolan global, tabel yang sama dengan aplikasi. Hanya untuk yang sudah masuk. */
export function Chat() {
  const user = useUser();
  const [items, setItems] = useState<Message[] | null>(null);
  const [failed, setFailed] = useState(false);

  const reload = useCallback(async () => {
    const res = await supabase()?.from("global_messages").select(MESSAGE_COLUMNS).order("created_at", { ascending: false }).limit(50);
    if (!res) return;
    setFailed(!!res.error);
    if (res.data) setItems(res.data as unknown as Message[]);
  }, []);

  useEffect(() => {
    const sb = supabase();
    if (!user || !sb) return;
    reload();
    const channel = sb.channel("web:global_messages")
      .on("postgres_changes", { event: "*", schema: "public", table: "global_messages" }, () => reload())
      .subscribe();
    return () => {
      sb.removeChannel(channel);
    };
  }, [user, reload]);

  if (user === undefined) return <div className="skeleton h-40 rounded-2xl" />;
  if (!user) return <Guest title="Masuk untuk ikut obrolan" text="Obrolan hanya bisa dibaca pengguna yang sudah masuk." next="/komunitas?tab=obrolan" />;

  async function send(content: string) {
    const res = await supabase()!.from("global_messages").insert({ user_id: user!.id, content });
    if (res.error) return limits.find(([code]) => res.error.message.includes(code))?.[1] ?? "Pesan gagal dikirim.";
    await reload();
    return "";
  }
  async function remove(id: string) {
    await supabase()!.from("global_messages").delete().eq("id", id);
    reload();
  }

  return (
    <section className="panel mx-auto max-w-xl">
      {/* Terbaru di bawah; kolom terbalik menjaga posisi gulir di pesan terbaru. */}
      <div className="flex max-h-[55dvh] flex-col-reverse overflow-y-auto">
        {failed ? (
          <p className="text-sm text-mute">Obrolan gagal dimuat.</p>
        ) : !items ? (
          <p className="text-sm text-mute">Memuat obrolan...</p>
        ) : !items.length ? (
          <p className="text-sm text-mute">Belum ada pesan.</p>
        ) : (
          <MessageList items={[...items].reverse()} me={user.id} onDelete={remove} />
        )}
      </div>
      <Composer max={500} placeholder="Tulis pesan..." onSend={send} />
    </section>
  );
}

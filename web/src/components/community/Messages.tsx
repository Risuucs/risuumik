import Link from "next/link";
import { useState } from "react";
import { Trash2 } from "lucide-react";
import { TitleBadge } from "@/components/TitleBadge";
import { UserAvatar } from "@/components/UserAvatar";
import { handleTag } from "@/lib/identity";
import { profileHref } from "@/lib/social";
import { relativeTime } from "@/lib/time";

export interface Message {
  id: string;
  user_id: string;
  content: string;
  created_at: string;
  profiles: { username: string; handle: string; tag_code: string; avatar_url: string | null; level: number; is_developer: boolean } | null;
}

export const MESSAGE_COLUMNS = "id, user_id, content, created_at, profiles(username, handle, tag_code, avatar_url, level, is_developer)";

export function MessageList({ items, me, moderator, onDelete }: {
  items: Message[];
  me?: string;
  /** Developer: tombol hapus juga tampil di pesan orang lain. */
  moderator?: boolean;
  onDelete: (message: Message) => void;
}) {
  return (
    <ul className="space-y-2">
      {items.map((m) => {
        const href = profileHref(m.profiles?.tag_code);
        const avatar = <UserAvatar name={m.profiles?.username ?? "Pembaca"} url={m.profiles?.avatar_url} size={34} />;
        const name = <b className="line-clamp-2 min-w-0 max-w-full break-words text-cyan">{m.profiles?.username ?? "Pembaca"}</b>;
        return (
        <li key={m.id} className="pop flex gap-2.5 rounded-xl bg-lift p-3">
          {/* Nama di sebelahnya sudah menjadi tautan untuk keyboard dan pembaca layar. */}
          {href ? <Link href={href} tabIndex={-1} aria-hidden className="shrink-0 self-start">{avatar}</Link> : avatar}
          <div className="min-w-0 flex-1">
            <div className="flex items-start gap-2 text-xs">
              <div className="flex min-w-0 flex-1 flex-wrap items-center gap-x-2 gap-y-1">
                {href ? <Link href={href} className="min-w-0 max-w-full">{name}</Link> : name}
                {m.profiles && <TitleBadge size="sm" level={m.profiles.level} developer={m.profiles.is_developer} />}
                <span className="shrink-0 text-dim">{relativeTime(m.created_at)}</span>
                {m.profiles && <span className="w-full break-all text-dim">{handleTag(m.profiles.handle, m.profiles.tag_code)}</span>}
              </div>
              {(m.user_id === me || moderator) && (
                <button type="button" aria-label="Hapus pesan" onClick={() => onDelete(m)} className="shrink-0 text-mute"><Trash2 size={14} /></button>
              )}
            </div>
            <p className="mt-1 whitespace-pre-wrap break-words text-sm">{m.content}</p>
          </div>
        </li>
        );
      })}
    </ul>
  );
}

export function Composer({ max, placeholder, onSend }: { max: number; placeholder: string; onSend: (text: string) => Promise<string> }) {
  // Teks yang sedang dikirim langsung tampil.
  const [pending, setPending] = useState("");

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = e.currentTarget;
    const button = form.querySelector("button")!;
    const status = form.querySelector("[role=status]")!;
    const text = String(new FormData(form).get("text")).trim();
    if (!text) return;
    button.disabled = true;
    status.textContent = "";
    setPending(text);
    form.reset();
    const error = await onSend(text).catch(() => "Gagal dikirim. Periksa koneksi.");
    if (error) {
      status.textContent = error;
      // Kembalikan teks agar bisa dikirim ulang, kecuali sudah mengetik yang baru.
      const input = form.elements.namedItem("text") as HTMLInputElement;
      input.value ||= text;
    }
    setPending("");
    button.disabled = false;
  }
  return (
    <form onSubmit={submit} className="mt-3">
      {pending && <p className="pop mb-2 whitespace-pre-wrap break-words rounded-xl bg-lift p-3 text-sm opacity-60">{pending} <span className="text-xs text-dim">Mengirim...</span></p>}
      <div className="flex gap-2">
        <input name="text" required maxLength={max} placeholder={placeholder} aria-label={placeholder} autoComplete="off"
          className="min-w-0 flex-1 rounded-xl border border-line bg-bg px-3 text-sm" />
        <button className="btn !py-2">Kirim</button>
      </div>
      <p role="status" className="mt-1 text-xs text-mute" />
    </form>
  );
}

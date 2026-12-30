import Link from "next/link";
import { useState } from "react";
import { Pin, Reply, Trash2, X } from "lucide-react";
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
  reply_to_id?: string | null;
  is_pinned?: boolean;
  profiles: { username: string; handle: string; tag_code: string; avatar_url: string | null; level: number; is_developer: boolean } | null;
}

export interface ReplyTarget {
  id: string;
  username: string;
  snippet: string;
}

export const MESSAGE_COLUMNS = "id, user_id, content, created_at, reply_to_id, is_pinned, profiles(username, handle, tag_code, avatar_url, level, is_developer)";

export function MessageList({
  items,
  me,
  moderator,
  onDelete,
  onReply,
}: {
  items: Message[];
  me?: string;
  /** Developer: tombol hapus juga tampil di pesan orang lain. */
  moderator?: boolean;
  onDelete: (message: Message) => void;
  onReply?: (message: Message) => void;
}) {
  const byId = new Map(items.map((m) => [m.id, m]));

  return (
    <ul className="space-y-2">
      {items.map((m) => {
        const href = profileHref(m.profiles?.tag_code);
        const avatar = <UserAvatar name={m.profiles?.username ?? "Pembaca"} url={m.profiles?.avatar_url} size={34} />;
        const name = <b className="line-clamp-2 min-w-0 max-w-full break-words text-cyan">{m.profiles?.username ?? "Pembaca"}</b>;
        const parent = m.reply_to_id ? byId.get(m.reply_to_id) : undefined;
        return (
          <li key={m.id} className={`pop flex gap-2.5 rounded-xl bg-lift p-3 ${m.is_pinned ? "ring-1 ring-cyan/40" : ""}`}>
            {/* Nama di sebelahnya sudah menjadi tautan untuk keyboard dan pembaca layar. */}
            {href ? <Link href={href} tabIndex={-1} aria-hidden className="shrink-0 self-start">{avatar}</Link> : avatar}
            <div className="min-w-0 flex-1">
              <div className="flex items-start gap-2 text-xs">
                <div className="flex min-w-0 flex-1 flex-wrap items-center gap-x-2 gap-y-1">
                  {href ? <Link href={href} className="min-w-0 max-w-full">{name}</Link> : name}
                  {m.profiles && <TitleBadge size="sm" level={m.profiles.level} developer={m.profiles.is_developer} />}
                  {m.is_pinned && (
                    <span className="inline-flex items-center gap-0.5 rounded-full bg-blue/25 px-1.5 py-px text-[10px] font-bold text-cyan">
                      <Pin size={10} aria-hidden />
                      PIN
                    </span>
                  )}
                  <span className="shrink-0 text-dim">{relativeTime(m.created_at)}</span>
                  {m.profiles && <span className="w-full break-all text-dim">{handleTag(m.profiles.handle, m.profiles.tag_code)}</span>}
                </div>
                <div className="flex shrink-0 items-center gap-1.5">
                  {onReply && (
                    <button
                      type="button"
                      aria-label="Balas pesan"
                      title="Balas pesan"
                      onClick={() => onReply(m)}
                      className="text-mute hover:text-cyan"
                    >
                      <Reply size={14} />
                    </button>
                  )}
                  {(m.user_id === me || moderator) && (
                    <button
                      type="button"
                      aria-label="Hapus pesan"
                      title="Hapus pesan"
                      onClick={() => onDelete(m)}
                      className="text-mute hover:text-red-400"
                    >
                      <Trash2 size={14} />
                    </button>
                  )}
                </div>
              </div>
              {m.reply_to_id && (
                <div className="mt-1.5 rounded-lg border-l-2 border-cyan/60 bg-bg/60 px-2.5 py-1 text-xs">
                  {parent ? (
                    <>
                      <span className="font-semibold text-cyan">{parent.profiles?.username ?? "Pembaca"}</span>
                      <p className="truncate text-mute">{parent.content}</p>
                    </>
                  ) : (
                    <p className="italic text-dim">Pesan telah dihapus</p>
                  )}
                </div>
              )}
              <p className="mt-1 whitespace-pre-wrap break-words text-sm">{m.content}</p>
            </div>
          </li>
        );
      })}
    </ul>
  );
}

export function Composer({
  max,
  placeholder,
  onSend,
  cooldownSeconds = 0,
  replyTarget = null,
  onCancelReply,
  onTyping,
}: {
  max: number;
  placeholder: string;
  onSend: (text: string) => Promise<string>;
  cooldownSeconds?: number;
  replyTarget?: ReplyTarget | null;
  onCancelReply?: () => void;
  onTyping?: () => void;
}) {
  // Teks yang sedang dikirim langsung tampil.
  const [pending, setPending] = useState("");
  const cooling = cooldownSeconds > 0;

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (cooling) return;
    const form = e.currentTarget;
    const button = form.querySelector("button[type=submit]") as HTMLButtonElement | null;
    const status = form.querySelector("[role=status]")!;
    const text = String(new FormData(form).get("text")).trim();
    if (!text) return;
    if (button) button.disabled = true;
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
    if (button && cooldownSeconds <= 0) button.disabled = false;
  }

  return (
    <form onSubmit={submit} className="mt-3">
      {pending && (
        <p className="pop mb-2 whitespace-pre-wrap break-words rounded-xl bg-lift p-3 text-sm opacity-60">
          {pending} <span className="text-xs text-dim">Mengirim...</span>
        </p>
      )}
      {replyTarget && (
        <div className="mb-2 flex items-center gap-2 rounded-xl border border-cyan/40 bg-lift px-3 py-1.5 text-xs">
          <Reply size={13} className="shrink-0 text-cyan" aria-hidden />
          <div className="min-w-0 flex-1">
            <span className="font-bold text-cyan">Membalas {replyTarget.username}</span>
            <p className="truncate text-mute">{replyTarget.snippet}</p>
          </div>
          {onCancelReply && (
            <button
              type="button"
              aria-label="Batal balas"
              onClick={onCancelReply}
              className="shrink-0 rounded p-1 text-mute hover:text-white"
            >
              <X size={14} />
            </button>
          )}
        </div>
      )}
      <div className="flex gap-2">
        <input
          name="text"
          required
          maxLength={max}
          placeholder={placeholder}
          aria-label={placeholder}
          autoComplete="off"
          onChange={() => onTyping?.()}
          className="min-w-0 flex-1 rounded-xl border border-line bg-bg px-3 text-sm"
        />
        <button type="submit" disabled={cooling} className="btn shrink-0 !py-2 disabled:opacity-60">
          {cooling ? `Tunggu ${cooldownSeconds}s` : "Kirim"}
        </button>
      </div>
      <p role="status" className="mt-1 text-xs text-mute" />
    </form>
  );
}

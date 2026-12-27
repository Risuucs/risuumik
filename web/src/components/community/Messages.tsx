import { Trash2 } from "lucide-react";
import { UserAvatar } from "@/components/UserAvatar";
import { relativeTime } from "@/lib/time";

export interface Message {
  id: string;
  user_id: string;
  content: string;
  created_at: string;
  profiles: { username: string; avatar_url: string | null } | null;
}

export const MESSAGE_COLUMNS = "id, user_id, content, created_at, profiles(username, avatar_url)";

export function MessageList({ items, me, onDelete }: { items: Message[]; me?: string; onDelete: (id: string) => void }) {
  return (
    <ul className="space-y-2">
      {items.map((m) => (
        <li key={m.id} className="flex gap-2.5 rounded-xl bg-lift p-3">
          <UserAvatar name={m.profiles?.username ?? "Pembaca"} url={m.profiles?.avatar_url} size={34} />
          <div className="min-w-0 flex-1">
            <div className="flex items-center gap-2 text-xs">
              <b className="truncate text-cyan">{m.profiles?.username ?? "Pembaca"}</b>
              <span className="shrink-0 text-dim">{relativeTime(m.created_at)}</span>
              {m.user_id === me && (
                <button type="button" aria-label="Hapus pesan" onClick={() => onDelete(m.id)} className="ml-auto shrink-0 text-mute"><Trash2 size={14} /></button>
              )}
            </div>
            <p className="mt-1 whitespace-pre-wrap break-words text-sm">{m.content}</p>
          </div>
        </li>
      ))}
    </ul>
  );
}

export function Composer({ max, placeholder, onSend }: { max: number; placeholder: string; onSend: (text: string) => Promise<string> }) {
  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = e.currentTarget;
    const button = form.querySelector("button")!;
    const status = form.querySelector("[role=status]")!;
    const text = String(new FormData(form).get("text")).trim();
    if (!text) return;
    button.disabled = true;
    status.textContent = "";
    const error = await onSend(text);
    if (error) status.textContent = error;
    else form.reset();
    button.disabled = false;
  }
  return (
    <form onSubmit={submit} className="mt-3">
      <div className="flex gap-2">
        <input name="text" required maxLength={max} placeholder={placeholder} aria-label={placeholder} autoComplete="off"
          className="min-w-0 flex-1 rounded-lg border border-line bg-bg px-3 text-sm" />
        <button className="btn !py-2">Kirim</button>
      </div>
      <p role="status" className="mt-1 text-xs text-mute" />
    </form>
  );
}

"use client";
import { useEffect, useRef, useState } from "react";
import type { AdminUser } from "./Users";
import { BAN_DURATIONS } from "@/lib/ban";
import { levelFor, titleFor } from "@/lib/level";
import { supabase } from "@/lib/supabase/client";

type Props = { user: AdminUser; onClose: () => void; onDone: (message: string) => void };

const MAX_DELTA = 100000;
const num = (n: number) => n.toLocaleString("id-ID");
const field = "w-full rounded-xl border border-line bg-bg px-3 py-3";
const chip = (on: boolean) => `rounded-full border px-4 py-2 text-sm ${on ? "border-blue bg-blue" : "border-line bg-lift"}`;

function Modal({ title, onClose, onSubmit, submit, disabled, children }: {
  title: string; onClose: () => void; onSubmit: () => Promise<void>; submit: string; disabled?: boolean; children: React.ReactNode;
}) {
  const ref = useRef<HTMLDialogElement>(null);
  const [busy, setBusy] = useState(false);
  useEffect(() => {
    if (!ref.current?.open) ref.current?.showModal();
  }, []);
  return (
    <dialog ref={ref} aria-labelledby="modal-judul" onCancel={(e) => { e.preventDefault(); onClose(); }} onClose={onClose}
      className="m-auto max-h-[90dvh] w-[min(92vw,26rem)] overflow-y-auto rounded-3xl border border-line bg-card p-5 text-ink backdrop:bg-black/70">
      <form className="space-y-3" onSubmit={async (e) => {
        e.preventDefault();
        setBusy(true);
        await onSubmit().finally(() => setBusy(false));
      }}>
        <h2 id="modal-judul" className="break-words font-head text-lg font-bold">{title}</h2>
        {children}
        <div className="flex justify-end gap-2">
          <button type="button" onClick={onClose} className="rounded-xl px-4 py-3 text-mute">Batal</button>
          <button className="btn" disabled={busy || disabled}>{submit}</button>
        </div>
      </form>
    </dialog>
  );
}

function Reason({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  return <input value={value} onChange={(e) => onChange(e.target.value)} maxLength={300}
    placeholder="Alasan (opsional)" aria-label="Alasan" className={field} />;
}

export function ExpDialog({ user, onClose, onDone }: Props) {
  const [amount, setAmount] = useState("");
  const [reason, setReason] = useState("");
  const delta = Number(amount);
  const valid = Number.isInteger(delta) && delta !== 0 && Math.abs(delta) <= MAX_DELTA;
  const exp = Math.min(2_000_000_000, Math.max(0, user.exp + (valid ? delta : 0)));
  const level = levelFor(exp);

  async function save() {
    if (delta <= -1000 && !window.confirm(`Kurangi ${num(-delta)} EXP dari ${user.username}?`)) return;
    const { error } = await supabase()!.rpc("admin_adjust_exp", { p_target_id: user.id, p_delta: delta, p_reason: reason });
    onDone(error ? `Gagal mengubah EXP ${user.username}.` : `EXP ${user.username} diubah ${delta > 0 ? "+" : ""}${num(delta)}.`);
  }

  return (
    <Modal title={`Atur EXP ${user.username}`} onClose={onClose} onSubmit={save} submit="Simpan" disabled={!valid}>
      <div className="flex flex-wrap gap-2">
        {[100, 500, 1000, -100].map((n) => (
          <button key={n} type="button" aria-pressed={delta === n} className={chip(delta === n)} onClick={() => setAmount(String(n))}>
            {n > 0 ? "+" : ""}{num(n)}
          </button>
        ))}
      </div>
      <input type="number" value={amount} onChange={(e) => setAmount(e.target.value)} min={-MAX_DELTA} max={MAX_DELTA} step={1}
        placeholder="Jumlah, mis. 250 atau -250" aria-label="Jumlah EXP" className={field} />
      <p aria-live="polite" className="rounded-xl bg-lift p-3 text-sm">
        {num(user.exp)} EXP (Lv {user.level}) menjadi <b className="text-cyan">{num(exp)} EXP · Lv {level} {titleFor(level, user.is_developer)}</b>
      </p>
      <Reason value={reason} onChange={setReason} />
    </Modal>
  );
}

export function BanDialog({ user, onClose, onDone }: Props) {
  const [hours, setHours] = useState<number | null>(24);
  const [reason, setReason] = useState("");

  async function save() {
    const label = BAN_DURATIONS.find(([, h]) => h === hours)![0];
    if (!window.confirm(`Blokir ${user.username} (${label})?`)) return;
    const { error } = await supabase()!.rpc("admin_ban_user", { p_target_id: user.id, p_hours: hours, p_reason: reason });
    onDone(error ? `Gagal memblokir ${user.username}.` : `${user.username} diblokir (${label}).`);
  }

  return (
    <Modal title={`Blokir ${user.username}`} onClose={onClose} onSubmit={save} submit="Blokir">
      <p className="text-sm text-mute">Akun tetap bisa masuk dan membaca, tetapi tidak bisa mengirim pesan, komentar, atau ulasan.</p>
      <div className="flex flex-wrap gap-2">
        {BAN_DURATIONS.map(([label, h]) => (
          <button key={label} type="button" aria-pressed={hours === h} className={chip(hours === h)} onClick={() => setHours(h)}>{label}</button>
        ))}
      </div>
      <Reason value={reason} onChange={setReason} />
    </Modal>
  );
}

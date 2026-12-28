"use client";
import { useEffect, useState } from "react";
import { banDuration, dateTime } from "@/lib/ban";
import { supabase } from "@/lib/supabase/client";

interface Log {
  id: number;
  action: "adjust_exp" | "delete_message" | "delete_comment" | "delete_review" | "ban_user" | "unban_user";
  amount: number | null;
  reason: string | null;
  created_at: string;
  actor_name: string | null;
  target_name: string | null;
}

const LABELS: Record<Log["action"], string> = {
  adjust_exp: "mengubah EXP",
  delete_message: "menghapus pesan",
  delete_comment: "menghapus komentar",
  delete_review: "menghapus ulasan",
  ban_user: "memblokir",
  unban_user: "membuka blokir",
};

function detail(l: Log) {
  if (l.action === "adjust_exp") return `${l.amount! > 0 ? "+" : ""}${l.amount!.toLocaleString("id-ID")} EXP`;
  if (l.action === "ban_user") return banDuration(l.amount);
  return "";
}

export function Logs() {
  const [logs, setLogs] = useState<Log[] | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    supabase()?.rpc("admin_list_logs", { p_limit: 100 }).then(({ data, error }) => {
      setFailed(!!error);
      if (data) setLogs(data as Log[]);
    });
  }, []);

  if (failed) return <p className="text-mute">Log gagal dimuat.</p>;
  if (!logs) return <p className="text-mute">Memuat log...</p>;
  if (!logs.length) return <p className="text-mute">Belum ada tindakan moderasi.</p>;
  return (
    <ul className="space-y-2">
      {logs.map((l) => (
        <li key={l.id} className="panel !p-3 text-sm">
          <p className="break-words">
            <b className="text-cyan">{l.actor_name ?? "Akun terhapus"}</b> {LABELS[l.action]}{" "}
            <b>{l.target_name ?? "tamu/akun terhapus"}</b>
            {detail(l) && ` · ${detail(l)}`}
          </p>
          {l.reason && <p className="break-words text-mute">Alasan: {l.reason}</p>}
          <p className="text-xs text-dim">{dateTime(l.created_at)}</p>
        </li>
      ))}
    </ul>
  );
}

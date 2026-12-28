"use client";
import { useEffect, useState } from "react";
import type { Ban } from "./ban";
import { supabase } from "./supabase/client";

/** Hanya untuk menampilkan tombol; izin sebenarnya diperiksa fungsi admin di database. */
export function useDeveloper(userId: string | undefined) {
  const [developer, setDeveloper] = useState(false);
  useEffect(() => {
    setDeveloper(false);
    if (!userId) return;
    let current = true;
    supabase()?.from("profiles").select("is_developer").eq("id", userId).single().then(({ data }) => {
      if (current) setDeveloper(!!data?.is_developer);
    });
    return () => {
      current = false;
    };
  }, [userId]);
  return developer;
}

/** null = tidak diblokir, undefined = gagal dicek. */
async function fetchBan(): Promise<Ban | null | undefined> {
  const res = await supabase()?.rpc("my_ban_status").maybeSingle();
  if (!res || res.error) return undefined;
  const row = res.data as { is_banned: boolean; banned_until: string | null; reason: string | null } | null;
  return row?.is_banned ? { until: row.banned_until, reason: row.reason } : null;
}

/** Status blokir akun yang masuk, plus isi popup saat database menolak kiriman. */
export function useBan(userId: string | undefined) {
  const [ban, setBan] = useState<Ban | null>(null);
  const [alert, setAlert] = useState<Ban | null>(null);

  useEffect(() => {
    setBan(null);
    setAlert(null);
    if (!userId) return;
    let current = true;
    fetchBan().then((found) => {
      if (current) setBan(found ?? null);
    }, () => {});
    return () => {
      current = false;
    };
  }, [userId]);

  /** true bila error berasal dari blokir; popup dibuka dengan detail terbaru. */
  async function blocked(error: { message: string }) {
    if (!error.message.includes("akun_diblokir")) return false;
    const latest = await fetchBan().catch(() => undefined);
    if (latest) setBan(latest);
    setAlert(latest ?? ban ?? { until: undefined, reason: null });
    return true;
  }

  return { ban, alert, blocked, close: () => setAlert(null) };
}

const KINDS = { message: "pesan", comment: "komentar", review: "ulasan" };

/** Hapus milik pengguna lain. true bila sudah hilang dari database. */
export async function adminDelete(kind: keyof typeof KINDS, id: string) {
  if (!window.confirm(`Hapus ${KINDS[kind]} pengguna lain? Tidak bisa dibatalkan.`)) return false;
  const res = await supabase()?.rpc(`admin_delete_${kind}`, { [`p_${kind}_id`]: id });
  if (!res) return false;
  if (res.error && !res.error.message.includes("sudah_dihapus")) {
    window.alert(`Gagal menghapus ${KINDS[kind]}.`);
    return false;
  }
  return true;
}

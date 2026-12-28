"use client";
import { useEffect, useState } from "react";
import { banText } from "./ban";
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

/** Pesan ramah bila database menolak kiriman karena akun diblokir; null untuk error lain. */
export async function banMessage(error: { message: string }) {
  if (!error.message.includes("akun_diblokir")) return null;
  const { data } = (await supabase()?.rpc("my_ban_status").maybeSingle()) ?? {};
  return banText((data as { banned_until: string | null } | null | undefined)?.banned_until);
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

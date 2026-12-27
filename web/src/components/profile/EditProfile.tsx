"use client";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { supabase } from "@/lib/supabase/client";

/** Perkecil ke maksimal 512 px JPEG; bucket membatasi 2 MB. */
async function toJpeg(file: File): Promise<Blob> {
  const bitmap = await createImageBitmap(file);
  const scale = Math.min(1, 512 / Math.max(bitmap.width, bitmap.height));
  const canvas = document.createElement("canvas");
  canvas.width = Math.max(1, Math.round(bitmap.width * scale));
  canvas.height = Math.max(1, Math.round(bitmap.height * scale));
  canvas.getContext("2d")!.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  return new Promise((ok, fail) => canvas.toBlob((b) => (b ? ok(b) : fail(new Error("gagal"))), "image/jpeg", 0.85));
}

export function EditProfile({ userId, username, petName }: { userId: string; username: string; petName: string }) {
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const sb = supabase();
    if (!sb) return;
    const data = new FormData(e.currentTarget);
    const file = data.get("avatar");
    const changes: Record<string, string> = {
      username: String(data.get("username")).trim(),
      pet_name: String(data.get("pet")).trim(),
    };
    setBusy(true);
    setMessage("");
    try {
      if (file instanceof File && file.size) {
        // Path sama dengan aplikasi, jadi foto lama tertimpa.
        const path = `${userId}/avatar.jpg`;
        const bucket = sb.storage.from("avatars");
        const { error } = await bucket.upload(path, await toJpeg(file), { upsert: true, contentType: "image/jpeg" });
        if (error) throw error;
        changes.avatar_url = `${bucket.getPublicUrl(path).data.publicUrl}?v=${Date.now()}`;
      }
      const { error } = await sb.from("profiles").update(changes).eq("id", userId);
      if (error) throw error;
      setMessage("Profil tersimpan.");
      router.refresh();
    } catch {
      setMessage("Gagal menyimpan profil. Periksa isian dan koneksi.");
    }
    setBusy(false);
  }

  const field = "mt-1 w-full rounded-lg border border-line bg-lift p-2.5 text-ink";
  return (
    <details className="panel">
      <summary className="cursor-pointer font-bold">Edit Profil</summary>
      <form onSubmit={submit} className="mt-3 space-y-3 text-sm text-mute">
        <label className="block">Username<input name="username" defaultValue={username} required maxLength={30} pattern=".*\S.*" className={field} /></label>
        <label className="block">Nama pet<input name="pet" defaultValue={petName} required maxLength={20} pattern=".*\S.*" className={field} /></label>
        <label className="block">Foto profil<input name="avatar" type="file" accept="image/jpeg,image/png,image/webp" className={field} /></label>
        <button className="btn w-full" disabled={busy}>{busy ? "Menyimpan..." : "Simpan"}</button>
        <p role="status">{message}</p>
      </form>
    </details>
  );
}

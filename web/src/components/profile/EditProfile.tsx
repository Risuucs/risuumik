"use client";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { ImagePlus } from "lucide-react";
import { AvatarCrop } from "@/components/profile/AvatarCrop";
import { UserAvatar } from "@/components/UserAvatar";
import { identityError, NAME_MAX, HANDLE_MAX, HANDLE_PATTERN } from "@/lib/identity";
import { supabase } from "@/lib/supabase/client";

const OPEN_IN_BROWSER = "Bila dibuka dari WhatsApp atau Instagram, buka lewat Chrome atau Safari.";
const LOAD_ERROR = `Gagal memproses gambar. Coba foto JPG, PNG, atau WebP lain. ${OPEN_IN_BROWSER}`;
/** Peramban di dalam aplikasi yang sering memblokir pemilih file. */
const IN_APP = /FBAN|FBAV|Instagram|WhatsApp|Line\/|; wv\)/;

export function EditProfile({ userId, name, handle, avatarUrl }: {
  userId: string; name: string; handle: string; avatarUrl: string | null;
}) {
  const router = useRouter();
  const input = useRef<HTMLInputElement>(null);
  const latest = useRef(0);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [photoNote, setPhotoNote] = useState("");
  const [picked, setPicked] = useState<HTMLImageElement | null>(null);
  const [photo, setPhoto] = useState<{ blob: Blob; url: string } | null>(null);

  // Object URL dilepas saat diganti, dibatalkan, atau komponen ditutup.
  useEffect(() => () => { if (picked) URL.revokeObjectURL(picked.src); }, [picked]);
  useEffect(() => () => { if (photo) URL.revokeObjectURL(photo.url); }, [photo]);

  function openPicker() {
    const node = input.current!;
    node.value = ""; // foto yang sama bisa dipilih lagi
    setPhotoNote(IN_APP.test(navigator.userAgent) ? `Jika galeri tidak terbuka: ${OPEN_IN_BROWSER}` : "");
    node.click();
  }

  function load(file: File | undefined) {
    if (!file) return;
    const id = ++latest.current;
    const url = URL.createObjectURL(file);
    const image = new Image();
    const fail = () => {
      URL.revokeObjectURL(url);
      if (id !== latest.current) return;
      setPicked(null);
      setPhotoNote(LOAD_ERROR);
    };
    image.onload = () => {
      if (!image.naturalWidth || !image.naturalHeight) return fail();
      if (id !== latest.current) return URL.revokeObjectURL(url);
      setPhotoNote("");
      setPicked(image);
    };
    image.onerror = fail;
    image.src = url;
  }

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const sb = supabase();
    if (!sb) return;
    const data = new FormData(e.currentTarget);
    const changes: Record<string, string> = {
      username: String(data.get("name")).trim(),
      handle: String(data.get("handle")).trim(),
    };
    const invalid = identityError(changes.username, changes.handle);
    if (invalid) return setMessage(invalid);
    setBusy(true);
    setMessage("");
    try {
      if (photo) {
        // Path sama dengan aplikasi, jadi foto lama tertimpa.
        const path = `${userId}/avatar.jpg`;
        const bucket = sb.storage.from("avatars");
        const { error } = await bucket.upload(path, photo.blob, { upsert: true, contentType: "image/jpeg" })
          .catch((error: unknown) => ({ error }));
        if (error) {
          setMessage("Gagal mengunggah foto. Periksa koneksi lalu coba Simpan lagi.");
          return;
        }
        changes.avatar_url = `${bucket.getPublicUrl(path).data.publicUrl}?v=${Date.now()}`;
      }
      const { error } = await sb.from("profiles").update(changes).eq("id", userId);
      if (error?.code === "23505") return setMessage("Username sudah dipakai. Pilih yang lain.");
      if (error) throw error;
      setPhoto(null);
      setMessage("Profil tersimpan.");
      router.refresh();
    } catch {
      setMessage("Gagal menyimpan data profil. Periksa isian dan koneksi.");
    } finally {
      setBusy(false);
    }
  }

  const field = "mt-1 w-full rounded-xl border border-line bg-lift p-2.5 text-ink";
  return (
    <details className="panel">
      <summary className="cursor-pointer font-bold">Edit Profil</summary>
      <form onSubmit={submit} className="mt-3 space-y-3 text-sm text-mute">
        <label className="block">Nama<input name="name" defaultValue={name} required maxLength={NAME_MAX} pattern=".*\S.*" autoComplete="nickname" className={field} /></label>
        <label className="block">Username
          <input name="handle" defaultValue={handle} required maxLength={HANDLE_MAX} pattern={HANDLE_PATTERN}
            autoCapitalize="none" autoComplete="off" spellCheck={false} className={field}
            onInput={(e) => { e.currentTarget.value = e.currentTarget.value.toLowerCase(); }} />
          <span className="mt-1 block text-xs text-dim">Huruf kecil, angka, titik, atau garis bawah. 3–24 karakter.</span>
        </label>
        <fieldset>
          <legend>Foto profil</legend>
          <div className="mt-2 flex items-center gap-4">
            <UserAvatar name={name} url={photo?.url ?? avatarUrl} size={80} />
            <div className="min-w-0 flex-1">
              <button type="button" onClick={openPicker} disabled={busy} className="btn w-full !px-3">
                <ImagePlus size={18} className="shrink-0" aria-hidden />{photo ? "Ganti Foto" : "Pilih Foto dari Galeri"}
              </button>
              <p className="mt-1.5 text-xs text-dim">Format JPG, PNG, WebP • Maks. 2 MB</p>
              {photo && <p className="text-xs text-cyan">Foto baru belum disimpan. Tekan Simpan.</p>}
            </div>
          </div>
          <input ref={input} type="file" accept="image/*" hidden onChange={(e) => load(e.target.files?.[0])} />
          <p role="alert" className="mt-1.5 text-xs">{photoNote}</p>
        </fieldset>
        <button className="btn w-full" disabled={busy}>{busy ? "Menyimpan..." : "Simpan"}</button>
        <p role="status">{message}</p>
      </form>
      {picked && (
        <AvatarCrop image={picked} onReplace={openPicker} onCancel={() => setPicked(null)}
          onApply={(blob) => { setPhoto({ blob, url: URL.createObjectURL(blob) }); setPicked(null); setMessage(""); }}
          onError={() => { setPicked(null); setPhotoNote(LOAD_ERROR); }} />
      )}
    </details>
  );
}

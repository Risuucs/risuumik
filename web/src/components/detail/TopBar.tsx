"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import { ArrowLeft, Flag, X } from "lucide-react";
import { loginHref } from "@/lib/auth";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

const reasons = ["Gambar rusak atau tidak muncul", "Chapter salah atau hilang", "Informasi komik salah", "Konten tidak pantas", "Lainnya"];

export function TopBar({ title, comicKey }: { title: string; comicKey: string }) {
  const router = useRouter();
  const dialog = useRef<HTMLDialogElement>(null);
  const [reason, setReason] = useState(reasons[0]);
  const [note, setNote] = useState("");
  const [status, setStatus] = useState("");

  const user = useUser();
  const [busy, setBusy] = useState(false);

  /** Tabel `bug_reports` yang sama dengan aplikasi; maksimal 3 laporan per jam. */
  async function report() {
    const sb = supabase();
    if (!sb || !user) return;
    setBusy(true);
    const description = `${reason}\nKomik: ${title} (${comicKey})\nCatatan: ${note.trim() || "-"}`.slice(0, 1000);
    const { error } = await sb.from("bug_reports").insert({
      user_id: user.id,
      category: reason === "Konten tidak pantas" ? "lainnya" : "bug",
      description,
      app_version: "web",
    });
    if (error) setStatus(error.message.includes("laporan_batas_jam") ? "Batas 3 laporan per jam. Coba lagi nanti." : "Laporan gagal dikirim.");
    else {
      setStatus("Laporan terkirim. Terima kasih.");
      setNote("");
    }
    setBusy(false);
  }

  function goBack() {
    let fromReader = false;
    try {
      if (window.sessionStorage.getItem("risuumik:from-reader") === comicKey) {
        fromReader = true;
        window.sessionStorage.removeItem("risuumik:from-reader");
      }
    } catch {
      // Abaikan bila sessionStorage tidak tersedia.
    }
    const refIsReader = typeof document !== "undefined" && document.referrer.includes("/baca/");
    if (fromReader || refIsReader) {
      router.replace("/komik");
    } else if (window.history.length > 1) {
      router.back();
    } else {
      router.push("/komik");
    }
  }

  const icon = "grid size-11 place-items-center rounded-full border border-line bg-card hover:border-cyan";
  return (
    <div className="flex justify-between">
      <button type="button" className={icon} aria-label="Kembali" onClick={goBack}>
        <ArrowLeft size={20} />
      </button>
      <button type="button" className={icon} aria-label="Laporkan masalah"
        onClick={() => { setStatus(""); dialog.current?.showModal(); }}>
        <Flag size={18} />
      </button>
      <dialog ref={dialog} aria-labelledby="lapor" className="w-[calc(100%-2rem)] max-w-md rounded-3xl border border-line bg-card p-4 text-ink backdrop:bg-black/60">
        <div className="mb-3 flex items-center justify-between">
          <h2 id="lapor" className="font-head text-lg font-extrabold">Laporkan masalah</h2>
          <button type="button" aria-label="Tutup" className="grid size-9 place-items-center text-mute" onClick={() => dialog.current?.close()}>
            <X size={20} />
          </button>
        </div>
        <label className="mb-2 block text-sm text-mute">
          Masalah
          <select value={reason} onChange={(e) => setReason(e.target.value)} className="mt-1 w-full rounded-xl border border-line bg-lift p-2.5 text-ink">
            {reasons.map((r) => <option key={r}>{r}</option>)}
          </select>
        </label>
        <label className="block text-sm text-mute">
          Catatan (opsional)
          <textarea value={note} onChange={(e) => setNote(e.target.value)} maxLength={500} rows={3} className="mt-1 w-full rounded-xl border border-line bg-lift p-2.5 text-ink" />
        </label>
        {user ? (
          <button type="button" className="btn mt-3 w-full" disabled={busy} onClick={report}>Kirim laporan</button>
        ) : (
          <Link href={loginHref(`/komik/${comicKey}`)} className="btn mt-3 w-full">Masuk untuk mengirim</Link>
        )}
        <p role="status" className="mt-2 text-xs text-mute">{status}</p>
      </dialog>
    </div>
  );
}

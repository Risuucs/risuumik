"use client";
import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import { ArrowLeft, Flag, X } from "lucide-react";

const reasons = ["Gambar rusak atau tidak muncul", "Chapter salah atau hilang", "Informasi komik salah", "Konten tidak pantas", "Lainnya"];

export function TopBar({ title, comicKey }: { title: string; comicKey: string }) {
  const router = useRouter();
  const dialog = useRef<HTMLDialogElement>(null);
  const [reason, setReason] = useState(reasons[0]);
  const [note, setNote] = useState("");
  const [status, setStatus] = useState("");

  // Tahap 4: ganti isi fungsi ini dengan insert ke tabel laporan Supabase.
  async function report() {
    const text = `Laporan RisuuMik\nKomik: ${title} (${comicKey})\nMasalah: ${reason}\nCatatan: ${note.trim() || "-"}`;
    try {
      await navigator.clipboard.writeText(text);
      setStatus("Teks laporan disalin. Laporan belum terkirim otomatis.");
    } catch {
      setStatus("Gagal menyalin. Salin manual judul dan masalahnya.");
    }
  }

  const icon = "grid size-11 place-items-center rounded-full border border-line bg-card hover:border-cyan";
  return (
    <div className="flex justify-between">
      <button type="button" className={icon} aria-label="Kembali"
        onClick={() => (window.history.length > 1 ? router.back() : router.push("/komik"))}>
        <ArrowLeft size={20} />
      </button>
      <button type="button" className={icon} aria-label="Laporkan masalah"
        onClick={() => { setStatus(""); dialog.current?.showModal(); }}>
        <Flag size={18} />
      </button>
      <dialog ref={dialog} aria-labelledby="lapor" className="w-[calc(100%-2rem)] max-w-md rounded-2xl border border-line bg-card p-4 text-ink backdrop:bg-black/60">
        <div className="mb-3 flex items-center justify-between">
          <h2 id="lapor" className="font-head text-lg font-extrabold">Laporkan masalah</h2>
          <button type="button" aria-label="Tutup" className="grid size-9 place-items-center text-mute" onClick={() => dialog.current?.close()}>
            <X size={20} />
          </button>
        </div>
        <label className="mb-2 block text-sm text-mute">
          Masalah
          <select value={reason} onChange={(e) => setReason(e.target.value)} className="mt-1 w-full rounded-lg border border-line bg-lift p-2.5 text-ink">
            {reasons.map((r) => <option key={r}>{r}</option>)}
          </select>
        </label>
        <label className="block text-sm text-mute">
          Catatan (opsional)
          <textarea value={note} onChange={(e) => setNote(e.target.value)} maxLength={500} rows={3} className="mt-1 w-full rounded-lg border border-line bg-lift p-2.5 text-ink" />
        </label>
        <button type="button" className="btn mt-3 w-full" onClick={report}>Salin laporan</button>
        <p role="status" className="mt-2 text-xs text-mute">{status}</p>
      </dialog>
    </div>
  );
}

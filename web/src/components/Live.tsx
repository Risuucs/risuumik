"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { StarInput } from "@/components/StarInput";
import { db, type Stats } from "@/lib/public";

/** Statistik aplikasi, disegarkan tiap 30 detik. */
export function useStats(initial: Stats | null) {
  const [stats, setStats] = useState(initial);

  useEffect(() => setStats(initial), [initial]);

  useEffect(() => {
    if (!db) return;
    const client = db;
    const load = async () => {
      const { data } = await client.from("public_app_stats").select("*").maybeSingle();
      if (data) setStats(data as Stats);
    };
    load();
    const timer = setInterval(load, 30000);
    return () => clearInterval(timer);
  }, []);

  return stats;
}

export function LiveStats({ initial }: { initial: Stats | null }) {
  const stats = useStats(initial);
  const items = [
    ["Total unduhan", stats ? stats.total_downloads.toLocaleString("id-ID") : "–"],
    [`Rating dari ${stats?.review_count ?? 0} ulasan`, stats?.average_rating != null ? `${Number(stats.average_rating).toFixed(1)} / 5` : "Belum ada"],
  ];
  return (
    <div className="grid grid-cols-2 gap-3">
      {items.map(([label, value]) => (
        <div key={label} className="panel min-w-0 !p-4 sm:!p-5">
          <p className="break-words font-head text-2xl font-extrabold tabular-nums text-cyan sm:text-4xl">{value}</p>
          <p className="text-sm text-mute sm:text-base">{label}</p>
        </div>
      ))}
    </div>
  );
}

/** Formulir tamu. `footer` = keterangan tambahan di dalam kartu. */
export function ReviewForm({ footer }: { footer?: React.ReactNode }) {
  const router = useRouter();
  const [rating, setRating] = useState(0);
  const [message, setMessage] = useState("");
  const [busy, setBusy] = useState(false);

  async function send(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = e.currentTarget;
    const data = new FormData(form);
    setBusy(true);
    try {
      const res = await fetch("/api/reviews", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ name: data.get("name"), comment: data.get("comment"), rating }),
      });
      if (res.ok) {
        form.reset();
        setRating(0);
        setMessage("Ulasan terkirim.");
        router.refresh();
      } else setMessage((await res.json()).error);
    } catch {
      setMessage("Ulasan gagal dikirim. Periksa koneksi lalu coba lagi.");
    }
    setBusy(false);
  }

  const field = "w-full rounded-xl border border-line bg-lift p-3";
  return (
    <form onSubmit={send} className="panel flex h-full flex-col gap-3 !p-4 sm:!p-5">
      <h2 className="font-head text-xl font-bold">Ulasanmu</h2>
      <StarInput value={rating} onChange={setRating} />
      <input name="name" required maxLength={40} placeholder="Nama" aria-label="Nama" className={field} />
      <textarea name="comment" maxLength={1000} rows={3} placeholder="Ceritakan pendapatmu" aria-label="Komentar" className={`${field} min-h-[100px] flex-1 resize-none`} />
      <button className="btn self-start" disabled={busy || !rating}>Kirim ulasan</button>
      <p role="status" className="text-sm text-mute empty:hidden">{message}</p>
      {footer}
    </form>
  );
}

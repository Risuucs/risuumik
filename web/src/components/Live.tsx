"use client";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { Star } from "lucide-react";
import { db, type Stats } from "@/lib/public";

export function LiveStats({ initial }: { initial: Stats | null }) {
  const [stats, setStats] = useState(initial);
  const [online, setOnline] = useState<number | null>(null);

  useEffect(() => {
    if (!db) return;
    const client = db;
    const load = async () => {
      const { data } = await client.from("public_app_stats").select("*").maybeSingle();
      if (data) setStats(data as Stats);
    };
    load();
    const timer = setInterval(load, 30000);
    const channel = client.channel("risuumik:active_readers");
    channel
      .on("presence", { event: "sync" }, () => setOnline(Object.keys(channel.presenceState()).length))
      .subscribe();
    return () => {
      clearInterval(timer);
      client.removeChannel(channel);
    };
  }, []);

  const items = [
    ["Total unduhan", stats ? stats.total_downloads.toLocaleString("id-ID") : "–"],
    [`Rating dari ${stats?.review_count ?? 0} ulasan`, stats?.average_rating != null ? `${Number(stats.average_rating).toFixed(1)} / 5` : "Belum ada"],
    ["Sedang membaca", online ?? "–"],
  ];
  return (
    <div className="grid gap-3 sm:grid-cols-3">
      {items.map(([label, value]) => (
        <div key={String(label)} className="panel">
          <p className="font-head text-4xl font-extrabold tabular-nums text-cyan">{value}</p>
          <p className="text-mute">{label}</p>
        </div>
      ))}
    </div>
  );
}

export function ReviewForm() {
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

  const field = "w-full rounded-xl border border-cyan/20 bg-bg p-3";
  return (
    <form onSubmit={send} className="panel space-y-3">
      <div className="flex gap-1">
        {[1, 2, 3, 4, 5].map((n) => (
          <button key={n} type="button" onClick={() => setRating(n)} aria-label={`${n} bintang`} aria-pressed={rating === n}>
            <Star className={n <= rating ? "fill-star text-star" : "text-mute"} />
          </button>
        ))}
      </div>
      <input name="name" required maxLength={40} placeholder="Nama" aria-label="Nama" className={field} />
      <textarea name="comment" maxLength={1000} rows={3} placeholder="Ceritakan pendapatmu" aria-label="Komentar" className={field} />
      <button className="btn" disabled={busy || !rating}>Kirim ulasan</button>
      <p role="status" className="text-sm text-mute">{message}</p>
    </form>
  );
}

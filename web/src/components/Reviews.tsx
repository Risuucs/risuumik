"use client";
import { useEffect, useState } from "react";
import { BadgeCheck, ChevronDown, Smartphone, Star } from "lucide-react";
import { db, type Review } from "@/lib/public";

const PAGE = 6;

function Avatar({ review }: { review: Review }) {
  const [failed, setFailed] = useState(false);
  if (review.avatar_url && !failed)
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img src={review.avatar_url} alt="" width={40} height={40} onError={() => setFailed(true)}
        className="h-10 w-10 shrink-0 rounded-full object-cover" />
    );
  return (
    <span aria-hidden className="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-blue font-bold">
      {(Array.from(review.name.trim())[0] ?? "?").toUpperCase()}
    </span>
  );
}

function Card({ review: r }: { review: Review }) {
  return (
    <li className="panel flex min-w-0 flex-col gap-3 break-words">
      <div className="flex items-center gap-3">
        <Avatar review={r} />
        <div className="min-w-0 flex-1">
          <p className="truncate font-bold">{r.name}</p>
          {r.verified && r.username && <p className="truncate text-sm text-mute">@{r.username}</p>}
        </div>
        {r.verified && <span className="rounded-full border border-cyan/40 px-2 py-0.5 text-xs text-cyan">Pengguna</span>}
      </div>
      <p aria-label={`${r.rating} dari 5 bintang`} className="flex items-center gap-1">
        {[1, 2, 3, 4, 5].map((n) => (
          <Star key={n} size={16} aria-hidden className={n <= r.rating ? "fill-star text-star" : "text-mute"} />
        ))}
        <b className="ml-1 text-sm text-star">{r.rating.toFixed(1)}</b>
      </p>
      {r.comment && <p className="italic text-mute">&ldquo;{r.comment}&rdquo;</p>}
      {r.verified && (
        <div className="mt-auto flex justify-between border-t border-cyan/20 pt-3 text-xs text-mute">
          <span className="flex items-center gap-1"><Smartphone size={14} />Aplikasi RisuuMik</span>
          <span className="flex items-center gap-1"><BadgeCheck size={14} />Terverifikasi</span>
        </div>
      )}
    </li>
  );
}

export function Reviews({ initial }: { initial: Review[] }) {
  const [reviews, setReviews] = useState(initial);
  const [filter, setFilter] = useState(0);
  const [all, setAll] = useState(false);

  useEffect(() => setReviews(initial), [initial]);

  // Ulasan dari aplikasi muncul tanpa memuat ulang halaman.
  useEffect(() => {
    if (!db) return;
    const client = db;
    const timer = setInterval(async () => {
      const { data } = await client.rpc("list_reviews");
      if (data) setReviews(data as Review[]);
    }, 30000);
    return () => clearInterval(timer);
  }, []);

  const matched = filter ? reviews.filter((r) => r.rating === filter) : reviews;
  const shown = all ? matched : matched.slice(0, PAGE);
  const chips = [0, 5, 4, 3, 2, 1];

  return (
    <div className="mt-8">
      <div className="flex flex-wrap gap-2">
        {chips.map((n) => (
          <button key={n} type="button" aria-pressed={filter === n}
            onClick={() => { setFilter(n); setAll(false); }}
            className={`rounded-full border px-4 py-2 text-sm ${filter === n ? "border-blue bg-blue" : "border-cyan/30 text-mute"}`}>
            {n ? `★ ${n} Bintang` : "Semua Ulasan"}
            <span className="ml-2 opacity-80">{n ? reviews.filter((r) => r.rating === n).length : reviews.length}</span>
          </button>
        ))}
      </div>
      {matched.length === 0 ? (
        <p className="mt-5 text-mute">{filter ? "Belum ada ulasan dengan bintang ini." : "Belum ada ulasan. Jadilah yang pertama."}</p>
      ) : (
        <ul className="mt-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {shown.map((r) => <Card key={r.id} review={r} />)}
        </ul>
      )}
      {matched.length > PAGE && (
        <button type="button" onClick={() => setAll(!all)} aria-expanded={all}
          className="mx-auto mt-6 flex items-center gap-2 rounded-full border border-cyan/30 px-6 py-3">
          <ChevronDown size={18} className={all ? "rotate-180" : ""} />
          {all ? "Ringkas Ulasan" : `Lihat Semua Ulasan (${matched.length})`}
        </button>
      )}
    </div>
  );
}

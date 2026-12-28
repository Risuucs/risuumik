"use client";
import { Download, Star } from "lucide-react";
import { useStats } from "@/components/Live";
import type { Review, Stats } from "@/lib/public";

const iconBox = "grid size-9 place-items-center rounded-xl bg-lift text-mute";

/** Ringkasan unduhan, rating, dan sebaran bintang. Baris bintang = filter daftar ulasan. */
export function ReviewSummary({ initial, reviews, filter, onFilter }: {
  initial: Stats | null;
  reviews: Review[];
  filter: number;
  onFilter: (n: number) => void;
}) {
  const stats = useStats(initial);
  const average = stats?.average_rating;
  return (
    <section aria-label="Ringkasan statistik" className="flex h-full min-w-0 flex-col rounded-2xl border border-line bg-card p-4 sm:p-5">
      <div className="grid grid-cols-2 gap-3">
        <div className="min-w-0">
          <span className={iconBox}><Download size={18} aria-hidden /></span>
          <p className="mt-2 break-words font-head text-2xl font-extrabold tabular-nums text-cyan sm:text-3xl">
            {stats ? stats.total_downloads.toLocaleString("id-ID") : "–"}
          </p>
          <p className="text-xs text-mute">Total Unduhan</p>
        </div>
        <div className="min-w-0">
          <span className={iconBox}><Star size={18} aria-hidden /></span>
          <p className="mt-2 font-head text-2xl font-extrabold tabular-nums text-cyan sm:text-3xl">
            {average != null ? Number(average).toFixed(1) : "–"}
            <span className="ml-1 text-base text-mute">/ 5</span>
          </p>
          <p className="text-xs text-mute">Rating Rata-rata · dari {(stats?.review_count ?? 0).toLocaleString("id-ID")} ulasan</p>
        </div>
      </div>
      <ul className="mt-4 flex flex-1 flex-col justify-center border-t border-line pt-3">
        {[5, 4, 3, 2, 1].map((n) => {
          const count = reviews.filter((r) => r.rating === n).length;
          const percent = reviews.length ? (count / reviews.length) * 100 : 0;
          return (
            <li key={n}>
              <button type="button" aria-pressed={filter === n} onClick={() => onFilter(filter === n ? 0 : n)}
                aria-label={`Filter ${n} bintang, ${count} ulasan`}
                className={`flex h-8 w-full items-center gap-3 rounded-lg px-2 text-xs tabular-nums ${filter === n ? "bg-lift text-ink" : "text-mute"}`}>
                <span className="w-6 text-left">{n}★</span>
                <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-lift ring-1 ring-inset ring-line">
                  <span className="block h-full rounded-full bg-star" style={{ width: `${percent}%` }} />
                </span>
                <span className="w-8 text-right">{count}</span>
              </button>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

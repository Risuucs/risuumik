"use client";

import Link from "next/link";
import { useRef, useState } from "react";
import { FadeImage } from "@/components/FadeImage";
import type { RankedComic, RankingTab } from "@/lib/sources/types";

const TABS: { id: RankingTab; label: string }[] = [
  { id: "recommended", label: "Rekomendasi" },
  { id: "daily", label: "Rank Harian" },
  { id: "weekly", label: "Rank Mingguan" },
  { id: "all_time", label: "Rank All Time" },
];

const TYPE_LABELS: Record<string, string> = {
  manga: "Manga",
  manhwa: "Manhwa",
  manhua: "Manhua",
};

const STATUS_LABELS: Record<string, string> = {
  ongoing: "Ongoing",
  completed: "Tamat",
  hiatus: "Hiatus",
  cancelled: "Batal",
};

function rankColorClass(rank: number): string {
  if (rank === 1) return "text-star";
  if (rank === 2) return "text-cyan";
  if (rank === 3) return "text-orange-400";
  return "text-ink";
}

export function RankingStrip({ data }: { data: Record<RankingTab, RankedComic[]> }) {
  const [activeTab, setActiveTab] = useState<RankingTab>("recommended");
  const scrollerRef = useRef<HTMLDivElement>(null);

  const hasAny = TABS.some((t) => (data[t.id]?.length ?? 0) > 0);
  if (!hasAny) return null;

  const items = data[activeTab] ?? [];

  const handleSelectTab = (tab: RankingTab) => {
    setActiveTab(tab);
    if (scrollerRef.current) {
      scrollerRef.current.scrollTo({ left: 0, behavior: "smooth" });
    }
  };

  const scrollByOffset = (direction: -1 | 1) => {
    if (!scrollerRef.current) return;
    scrollerRef.current.scrollBy({ left: direction * 420, behavior: "smooth" });
  };

  return (
    <section aria-label="Peringkat komik" className="mb-8">
      <div className="mb-3 flex items-center justify-between gap-2">
        <h2 className="font-head text-xl font-extrabold text-ink">Peringkat</h2>
        <div className="hidden items-center gap-2 sm:flex">
          <button
            type="button"
            onClick={() => scrollByOffset(-1)}
            aria-label="Geser peringkat ke kiri"
            className="press flex size-8 items-center justify-center rounded-full border border-line bg-card text-lg font-bold text-ink hover:border-cyan hover:text-cyan focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan"
          >
            ‹
          </button>
          <button
            type="button"
            onClick={() => scrollByOffset(1)}
            aria-label="Geser peringkat ke kanan"
            className="press flex size-8 items-center justify-center rounded-full border border-line bg-card text-lg font-bold text-ink hover:border-cyan hover:text-cyan focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan"
          >
            ›
          </button>
        </div>
      </div>

      <div
        role="tablist"
        aria-label="Tab peringkat"
        className="-mx-4 mb-4 flex gap-2 overflow-x-auto px-4 pb-1"
      >
        {TABS.map((tab) => {
          const isActive = tab.id === activeTab;
          return (
            <button
              key={tab.id}
              type="button"
              role="tab"
              aria-selected={isActive}
              onClick={() => handleSelectTab(tab.id)}
              className={`press shrink-0 rounded-full border px-4 py-2 text-xs font-bold sm:text-sm ${
                isActive
                  ? "border-blue bg-blue text-white"
                  : "border-line bg-lift text-mute hover:border-cyan/50 hover:text-ink"
              }`}
            >
              {tab.label}
            </button>
          );
        })}
      </div>

      <div ref={scrollerRef} className="-mx-4 overflow-x-auto px-4 pb-2 snap-x snap-mandatory">
        {items.length ? (
          <ol key={activeTab} className="enter stagger flex gap-3">
            {items.map((comic, index) => {
              const rank = index + 1;
              const ratingLabel =
                typeof comic.rating === "number" && comic.rating > 0 ? comic.rating.toFixed(1) : null;
              const meta = [
                comic.type ? TYPE_LABELS[comic.type] : null,
                comic.status ? STATUS_LABELS[comic.status] : null,
              ]
                .filter(Boolean)
                .join(" • ");

              return (
                <li
                  key={`${comic.sourceId}:${comic.id}`}
                  className="w-[138px] shrink-0 snap-start sm:w-[152px]"
                >
                  <Link
                    href={`/komik/${comic.sourceId}:${comic.id}`}
                    className="lift group block rounded-2xl focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan"
                  >
                    <div className="relative aspect-[3/4] overflow-hidden rounded-2xl border border-line bg-card group-hover:border-cyan">
                      <FadeImage src={comic.cover} alt={comic.title} className="size-full" />
                      <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-bg via-bg/15 to-transparent" />
                      {ratingLabel && (
                        <span className="pointer-events-none absolute right-2 top-2 rounded-full border border-line bg-bg/85 px-1.5 py-0.5 text-[10px] font-bold text-star">
                          ★ {ratingLabel}
                        </span>
                      )}
                      <span
                        className={`pointer-events-none absolute bottom-1 left-2.5 font-head text-4xl font-black leading-none drop-shadow-[0_2px_8px_rgba(11,15,23,0.95)] ${rankColorClass(rank)}`}
                      >
                        {rank}
                      </span>
                    </div>
                    <p className="mt-2 line-clamp-2 min-h-[2.5rem] text-sm font-bold leading-snug text-ink">
                      {comic.title}
                    </p>
                    {meta && <p className="mt-0.5 truncate text-[11px] text-mute">{meta}</p>}
                  </Link>
                </li>
              );
            })}
          </ol>
        ) : (
          <p className="panel text-center text-sm text-mute">Belum ada peringkat untuk tab ini.</p>
        )}
      </div>
    </section>
  );
}

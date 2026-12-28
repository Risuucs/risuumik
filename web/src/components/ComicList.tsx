import { ScrollReveal } from "@/components/ScrollReveal";
import Link from "next/link";
import { Suspense } from "react";
import { Bookmark, Star } from "lucide-react";
import { ChapterLine, latestBatch } from "./LatestChapters";
import { FadeImage } from "./FadeImage";
import { comicKey, type ComicLanguage, type ComicStats, type ComicSummary } from "@/lib/sources/types";

const types = { manga: "Manga", manhwa: "Manhwa", manhua: "Manhua" };
const statuses = { ongoing: "Ongoing", completed: "Tamat", hiatus: "Hiatus", cancelled: "Dibatalkan" };

export function ComicList({ items, stats, language }: {
  items: ComicSummary[];
  /** Kunci: `comicKey`. */
  stats: Record<string, ComicStats>;
  language?: ComicLanguage;
}) {
  const batch = latestBatch(items, language);
  return (
    <ul className="grid gap-3 md:grid-cols-2">
      {items.map((c, i) => {
        const key = comicKey(c.sourceId, c.id);
        const s = stats[key];
        const meta = [c.type && types[c.type], c.status && statuses[c.status]].filter(Boolean).join(" · ");
        return (
          <ScrollReveal as="li" index={i % 2} key={key} className="min-w-0">
            <Link href={`/komik/${key}`} className="lift flex h-full gap-3 rounded-2xl border border-line bg-card p-3 hover:border-cyan focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan">
              <FadeImage src={c.cover} priority={i < 2} className="h-28 w-20 shrink-0 rounded-xl" />
              <div className="min-w-0 flex-1">
                <p className="truncate font-bold">{c.title}</p>
                {meta && <p className="text-xs text-mute">{meta}</p>}
                {(s?.follows != null || s?.rating != null) && (
                  <p className="mt-0.5 flex gap-3 text-xs text-mute">
                    {s.follows != null && (
                      <span className="flex items-center gap-1"><Bookmark size={12} aria-label="Pengikut" />{s.follows.toLocaleString("id-ID")}</span>
                    )}
                    {s.rating != null && (
                      <span className="flex items-center gap-1"><Star size={12} aria-label="Rating" className="fill-star text-star" />{s.rating.toFixed(1)}</span>
                    )}
                  </p>
                )}
                {c.description && <p className="mt-1 line-clamp-2 text-xs text-mute">{c.description}</p>}
                <Suspense fallback={<div className="skeleton mt-1 h-4 w-32" aria-hidden />}>
                  <ChapterLine sourceId={c.sourceId} comicId={c.id} language={language} batch={batch} />
                </Suspense>
              </div>
            </Link>
          </ScrollReveal>
        );
      })}
    </ul>
  );
}

export function ListSkeleton() {
  return (
    <div className="grid gap-3 md:grid-cols-2" role="status" aria-label="Memuat daftar">
      {Array.from({ length: 6 }, (_, i) => (
        <div key={i} className="skeleton h-[138px] rounded-2xl" />
      ))}
    </div>
  );
}

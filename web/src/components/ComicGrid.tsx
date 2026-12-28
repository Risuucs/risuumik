import { ScrollReveal } from "@/components/ScrollReveal";
import Link from "next/link";
import { FadeImage } from "./FadeImage";
import { Suspense } from "react";
import { ChapterPills, PillsSkeleton } from "./LatestChapters";
import { getProvider } from "@/lib/sources/registry";
import { comicKey, type ComicSummary, type ComicType } from "@/lib/sources/types";

const flags: Record<ComicType, [string, string]> = {
  manga: ["🇯🇵", "Manga"],
  manhwa: ["🇰🇷", "Manhwa"],
  manhua: ["🇨🇳", "Manhua"],
};

const grid = "grid grid-cols-2 gap-3 sm:grid-cols-4 lg:grid-cols-5";

export function ComicGrid({ items }: { items: ComicSummary[] }) {
  return (
    <ul className={grid}>
      {items.map((c, i) => (
        <ScrollReveal as="li" index={i % 5} key={comicKey(c.sourceId, c.id)} className="min-w-0">
          <Link href={`/komik/${comicKey(c.sourceId, c.id)}`} className="lift group block rounded-2xl focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan">
            <div className="relative aspect-[3/4] overflow-hidden rounded-2xl border border-line bg-card group-hover:border-cyan">
              <FadeImage src={c.cover} priority={i < 5} className="size-full" />
              <span className="absolute left-2 top-2 rounded bg-bg/85 px-1.5 py-0.5 text-[10px] font-bold text-cyan">
                {getProvider(c.sourceId)?.name ?? c.sourceId}
              </span>
              {c.type && (
                <span role="img" aria-label={flags[c.type][1]} title={flags[c.type][1]}
                  className="absolute bottom-2 right-2 rounded bg-bg/85 px-1.5 py-0.5 text-sm">
                  {flags[c.type][0]}
                </span>
              )}
            </div>
            <p className="mt-1.5 line-clamp-2 min-h-10 text-sm font-bold">{c.title}</p>
            <Suspense fallback={<PillsSkeleton />}>
              <ChapterPills sourceId={c.sourceId} comicId={c.id} />
            </Suspense>
          </Link>
        </ScrollReveal>
      ))}
    </ul>
  );
}

export function GridSkeleton() {
  return (
    <div className={grid} role="status" aria-label="Memuat komik">
      {Array.from({ length: 10 }, (_, i) => (
        <div key={i}>
          <div className="skeleton aspect-[3/4] rounded-2xl" />
          <div className="mt-1.5 h-10"><div className="skeleton h-4 w-3/4" /></div>
          <PillsSkeleton />
        </div>
      ))}
    </div>
  );
}

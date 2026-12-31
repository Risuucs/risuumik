import { ScrollReveal } from "@/components/ScrollReveal";
import Link from "next/link";
import { Suspense } from "react";
import { ComicGrid, GridSkeleton } from "@/components/ComicGrid";
import { RankingStripSkeleton, SpotlightSkeleton } from "@/components/home/HomeSkeletons";
import { RankingStrip } from "@/components/home/RankingStrip";
import { SpotlightCarousel } from "@/components/home/SpotlightCarousel";
import { Pagination } from "@/components/Pagination";
import { ErrorState } from "@/components/States";
import { pageOf, type Params } from "@/lib/search";
import { SourceNotice } from "@/components/SourceNotice";
import { getRanking, getSpotlight, listComics, providers } from "@/lib/sources/registry";
import type { ComicFilter, RankedComic, RankingTab } from "@/lib/sources/types";

const chips: [string, string, ComicFilter, string][] = [
  ["terbaru", "Terbaru", { sort: "latest" }, "/komik"],
  ["populer", "Populer", { sort: "popular" }, "/komik?sort=popular"],
  ["manhwa", "🇰🇷 Manhwa", { type: "manhwa" }, "/komik?type=manhwa"],
  ["manhua", "🇨🇳 Manhua", { type: "manhua" }, "/komik?type=manhua"],
  ["manga", "🇯🇵 Manga", { type: "manga" }, "/komik?type=manga"],
];

const homeHref = (tab: string, page = 1) => {
  const p = new URLSearchParams();
  if (tab !== "terbaru") p.set("tab", tab);
  if (page > 1) p.set("page", String(page));
  return p.size ? `/?${p}` : "/";
};

async function SpotlightSection() {
  const items = await getSpotlight(10);
  return <SpotlightCarousel items={items} />;
}

async function RankingSection() {
  const [recommended, daily, weekly, allTime] = await Promise.all([
    getRanking("recommended", 12),
    getRanking("daily", 12),
    getRanking("weekly", 12),
    getRanking("all_time", 12),
  ]);
  const data: Record<RankingTab, RankedComic[]> = {
    recommended,
    daily,
    weekly,
    all_time: allTime,
  };
  return <RankingStrip data={data} />;
}

async function Results({ tab, filter, page }: { tab: string; filter: ComicFilter; page: number }) {
  const { items, hasNext, failed, allFailed } = await listComics({ ...filter, page });
  if (allFailed) return <ErrorState message={`Gagal memuat dari ${failed.join(", ")}.`} />;
  return (
    <>
      <SourceNotice failed={failed} />
      {items.length ? <ComicGrid items={items} /> : <p className="panel text-center text-mute">Belum ada komik di halaman ini.</p>}
      <Pagination page={page} hasNext={hasNext} href={(n) => homeHref(tab, n)} />
    </>
  );
}

export default async function Home({ searchParams }: { searchParams: Promise<Params> }) {
  const params = await searchParams;
  const [active, , filter, all] = chips.find(([id]) => id === params.tab) ?? chips[0];
  const page = pageOf(params.page);

  return (
    <>
      <h1 className="sr-only">RisuuMik: baca komik di browser</h1>
      <Suspense fallback={<SpotlightSkeleton />}>
        <SpotlightSection />
      </Suspense>
      <Suspense fallback={<RankingStripSkeleton />}>
        <RankingSection />
      </Suspense>
      <nav aria-label="Kategori" className="-mx-4 mb-3 flex gap-2 overflow-x-auto px-4">
        {chips.map(([id, label]) => (
          <Link key={id} href={homeHref(id)} aria-current={id === active ? "true" : undefined}
            className={`press shrink-0 rounded-full px-4 py-2 text-sm font-bold ${id === active ? "bg-blue text-white" : "bg-lift text-mute"}`}>
            {label}
          </Link>
        ))}
      </nav>
      <div className="mb-3 flex justify-end">
        <Link href={all} className="text-sm font-bold text-cyan">Lihat Semua →</Link>
      </div>
      <Suspense key={`${active}:${page}`} fallback={<GridSkeleton />}>
        <Results tab={active} filter={filter} page={page} />
      </Suspense>
      <ScrollReveal>
      <p className="mt-8 text-center text-xs text-dim">
        Katalog dan gambar dari{" "}
        {providers.map((p, i) => (
          <span key={p.id}>
            {i > 0 && ", "}
            {p.website ? <a href={p.website} className="text-cyan underline">{p.name}</a> : p.name}
          </span>
        ))}
        . Terjemahan milik kelompok penerjemah masing-masing.
      </p>
      </ScrollReveal>
    </>
  );
}

import { Suspense } from "react";
import { ComicList, ListSkeleton } from "@/components/ComicList";
import { ExploreControls } from "@/components/ExploreControls";
import { Pagination } from "@/components/Pagination";
import { ErrorState } from "@/components/States";
import { parseSearch, searchHref, toFilter, type Params, type Search } from "@/lib/search";
import { listComics, providers } from "@/lib/sources/registry";
import { comicKey, type ComicStats, type ComicSummary, type Genre } from "@/lib/sources/types";

export const metadata = { title: "Daftar Komik - RisuuMik" };

/** Statistik hanya pelengkap: sumber yang gagal dilewati. */
async function statsFor(items: ComicSummary[]) {
  const all: Record<string, ComicStats> = {};
  await Promise.all(
    providers.map(async (p) => {
      const ids = items.filter((c) => c.sourceId === p.id).map((c) => c.id);
      try {
        for (const [id, s] of Object.entries(await p.getStats(ids))) all[comicKey(p.id, id)] = s;
      } catch {}
    }),
  );
  return all;
}

async function Results({ search }: { search: Search }) {
  const { items, hasNext, failed } = await listComics(toFilter(search), search.sources);
  if (!items.length && failed.length) return <ErrorState message={`Gagal memuat dari ${failed.join(", ")}.`} />;
  return (
    <>
      {items.length ? (
        <ComicList items={items} stats={await statsFor(items)} language={search.language || undefined} />
      ) : (
        <p className="panel text-center text-mute">Tidak ada komik yang cocok. Ubah kata kunci atau filter.</p>
      )}
      <Pagination page={search.page} hasNext={hasNext} href={(page) => searchHref({ ...search, page })} />
    </>
  );
}

// ID genre berbeda tiap sumber; untuk sekarang hanya dari sumber pertama.
async function genres(): Promise<Genre[]> {
  try {
    return await providers[0].getGenres();
  } catch {
    return [];
  }
}

export default async function Page({ searchParams }: { searchParams: Promise<Params> }) {
  const search = parseSearch(await searchParams);
  return (
    <>
      <h1 className="mb-3 font-head text-3xl font-extrabold">Daftar Komik</h1>
      <ExploreControls search={search} genres={await genres()} sources={providers.map(({ id, name }) => ({ id, name }))} />
      <Suspense key={searchHref(search)} fallback={<ListSkeleton />}>
        <Results search={search} />
      </Suspense>
    </>
  );
}

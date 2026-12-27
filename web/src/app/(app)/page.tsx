import Link from "next/link";
import { ComicGrid } from "@/components/ComicGrid";
import { listComics } from "@/lib/sources/registry";
import type { ComicFilter } from "@/lib/sources/types";

const chips: [string, string, ComicFilter][] = [
  ["terbaru", "Terbaru", { sort: "latest" }],
  ["populer", "Populer", { sort: "popular" }],
  ["manhwa", "🇰🇷 Manhwa", { type: "manhwa" }],
  ["manhua", "🇨🇳 Manhua", { type: "manhua" }],
  ["manga", "🇯🇵 Manga", { type: "manga" }],
];

export default async function Home({ searchParams }: { searchParams: Promise<{ tab?: string | string[] }> }) {
  const { tab } = await searchParams;
  const [active, , filter] = chips.find(([id]) => id === tab) ?? chips[0];
  const { items } = await listComics(filter);

  return (
    <>
      <h1 className="sr-only">RisuuMik: baca komik di browser</h1>
      <nav aria-label="Kategori" className="-mx-4 mb-4 flex gap-2 overflow-x-auto px-4">
        {chips.map(([id, label]) => (
          <Link key={id} href={id === "terbaru" ? "/" : `/?tab=${id}`} aria-current={id === active ? "true" : undefined}
            className={`shrink-0 rounded-full px-4 py-2 text-sm font-bold ${id === active ? "bg-blue text-white" : "bg-lift text-mute"}`}>
            {label}
          </Link>
        ))}
      </nav>
      {items.length ? (
        <ComicGrid items={items} />
      ) : (
        <p className="panel text-mute">Daftar belum bisa dimuat. Muat ulang halaman sebentar lagi.</p>
      )}
      <p className="mt-8 text-center text-xs text-dim">
        Katalog dan gambar dari <a href="https://mangadex.org" className="text-cyan underline">MangaDex</a>. Terjemahan milik kelompok penerjemah masing-masing.
      </p>
    </>
  );
}

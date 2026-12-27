import { getProvider } from "@/lib/sources/registry";
import { comicKey, type ComicSummary, type ComicType } from "@/lib/sources/types";

const flags: Record<ComicType, [string, string]> = {
  manga: ["🇯🇵", "Manga"],
  manhwa: ["🇰🇷", "Manhwa"],
  manhua: ["🇨🇳", "Manhua"],
};

export function ComicGrid({ items }: { items: ComicSummary[] }) {
  return (
    <ul className="grid grid-cols-2 gap-3 sm:grid-cols-4 lg:grid-cols-5">
      {items.map((c) => (
        <li key={comicKey(c.sourceId, c.id)} className="min-w-0">
          <div className="relative aspect-[3/4] overflow-hidden rounded-xl border border-line bg-card">
            {c.cover && (
              // Sudah lewat /api/img; tidak perlu pengolahan gambar tambahan.
              // eslint-disable-next-line @next/next/no-img-element
              <img src={c.cover} alt="" loading="lazy" className="size-full object-cover" />
            )}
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
          <p className="mt-1.5 line-clamp-2 text-sm font-bold">{c.title}</p>
        </li>
      ))}
    </ul>
  );
}

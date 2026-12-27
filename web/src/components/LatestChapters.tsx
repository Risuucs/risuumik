import { getProvider } from "@/lib/sources/registry";
import type { ChapterItem, ComicLanguage } from "@/lib/sources/types";
import { relativeTime } from "@/lib/time";

/** Gagal memuat chapter tidak boleh merusak kartu: hasilnya null. */
export async function latest(sourceId: string, comicId: string, count: number, language?: ComicLanguage) {
  try {
    return (await getProvider(sourceId)?.getLatestChapters(comicId, count, language)) ?? [];
  } catch {
    return null;
  }
}

const label = (c: ChapterItem) => (c.number === null ? c.title : `Ch. ${c.number}`);

export async function ChapterPills({ sourceId, comicId }: { sourceId: string; comicId: string }) {
  const chapters = await latest(sourceId, comicId, 2);
  return (
    <ul className="mt-1.5 space-y-1">
      {!chapters?.length && (
        <li className="rounded-lg bg-lift px-2.5 py-1.5 text-xs text-mute">{chapters ? "Belum ada chapter" : "Chapter belum termuat"}</li>
      )}
      {chapters?.map((c) => (
        <li key={c.id} className="flex justify-between gap-2 rounded-lg bg-lift px-2.5 py-1.5 text-xs">
          <span className="truncate font-bold">{label(c)}</span>
          <span className="shrink-0 text-mute">{relativeTime(c.publishedAt)}</span>
        </li>
      ))}
    </ul>
  );
}

export const PillsSkeleton = () => (
  <div className="mt-1.5 space-y-1" aria-hidden>
    <div className="skeleton h-7" />
    <div className="skeleton h-7" />
  </div>
);

export async function ChapterLine({ sourceId, comicId, language }: { sourceId: string; comicId: string; language?: ComicLanguage }) {
  const chapters = await latest(sourceId, comicId, 1, language);
  const c = chapters?.[0];
  if (!c) return <p className="mt-1 text-xs text-mute">{chapters ? "Belum ada chapter" : "Chapter belum termuat"}</p>;
  return (
    <p className="mt-1 truncate text-xs">
      <span className="font-bold text-cyan">{c.number === null ? c.title : `Chapter ${c.number}`}</span>
      <span className="text-mute"> • {relativeTime(c.publishedAt)}</span>
    </p>
  );
}

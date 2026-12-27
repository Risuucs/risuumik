import Link from "next/link";
import { notFound } from "next/navigation";
import { Reader } from "@/components/reader/Reader";
import { ErrorState } from "@/components/States";
import { chapterLabel, neighbours } from "@/lib/chapters";
import { getProvider } from "@/lib/sources/registry";
import { parseComicKey, SourceError, type ChapterInfo, type ChapterPages, type ComicLanguage } from "@/lib/sources/types";

export const metadata = { title: "Baca - RisuuMik" };

/** `chapterId` di URL berbentuk `sourceId:idChapter`. */
export default async function Page({ params }: { params: Promise<{ chapterId: string }> }) {
  const key = parseComicKey(decodeURIComponent((await params).chapterId));
  const provider = key && getProvider(key.sourceId);
  if (!key || !provider) notFound();
  const chapterId = key.comicId;

  let chapter: ChapterInfo;
  let pages: ChapterPages | null = null;
  try {
    chapter = await provider.getChapter(chapterId);
    if (!chapter.externalUrl) pages = await provider.getPages(chapterId);
  } catch (e) {
    if (e instanceof SourceError && (e.status === 404 || e.status === 400)) notFound();
    return (
      <Notice>
        <ErrorState message={e instanceof SourceError ? e.message : "Chapter gagal dimuat."} />
      </Notice>
    );
  }

  const back = `/komik/${provider.id}:${chapter.comicId}`;
  if (!pages) {
    return (
      <Notice back={back}>
        <div className="panel text-center">
          <h1 className="font-head text-xl font-extrabold">{chapter.comicTitle}</h1>
          <p className="my-3 text-sm text-mute">{chapterLabel(chapter)} hanya bisa dibaca di situs resminya.</p>
          <a href={chapter.externalUrl!} target="_blank" rel="noopener noreferrer" className="btn w-full">
            Buka di {new URL(chapter.externalUrl!).hostname}
          </a>
        </div>
      </Notice>
    );
  }

  // Gagal memuat daftar tidak menghalangi membaca; hanya navigasi chapter yang mati.
  const list = await provider.getChapters(chapter.comicId, chapter.language as ComicLanguage).catch(() => []);
  const { prev, next } = neighbours(list, chapterId);

  return (
    <Reader
      key={chapterId}
      sourceId={provider.id}
      comicId={chapter.comicId}
      chapterId={chapterId}
      comicTitle={chapter.comicTitle}
      label={chapterLabel(chapter)}
      pages={pages.pages}
      saverPages={pages.saverPages}
      chapters={list.map((c) => ({ id: c.id, label: [chapterLabel(c), c.group].filter(Boolean).join(" · ") }))}
      prevId={prev?.id ?? null}
      nextId={next?.id ?? null}
    />
  );
}

function Notice({ back = "/komik", children }: { back?: string; children: React.ReactNode }) {
  return (
    <main className="mx-auto grid min-h-dvh max-w-md content-center gap-3 px-4">
      {children}
      <Link href={back} className="text-center text-sm text-cyan underline">Kembali</Link>
    </main>
  );
}

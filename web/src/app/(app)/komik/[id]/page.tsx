import Link from "next/link";
import { notFound } from "next/navigation";
import { cache, Suspense } from "react";
import { InfoTabs, Synopsis } from "@/components/detail/About";
import { Comments } from "@/components/community/Comments";
import { ChapterList, type ChapterRow } from "@/components/detail/ChapterList";
import { ContinueButton } from "@/components/detail/ContinueButton";
import { Shelf } from "@/components/detail/Shelf";
import { TopBar } from "@/components/detail/TopBar";
import { ErrorState } from "@/components/States";
import { FadeImage } from "@/components/FadeImage";
import { chapterLabel } from "@/lib/chapters";
import { getProvider } from "@/lib/sources/registry";
import {
  comicKey,
  parseComicKey,
  SourceError,
  type ChapterItem,
  type ComicDetail,
  type ComicLanguage,
  type ComicSourceProvider,
  type ComicStats,
} from "@/lib/sources/types";
import { relativeTime } from "@/lib/time";

type Props = { params: Promise<{ id: string }>; searchParams: Promise<{ lang?: string | string[] }> };

const types = { manga: "Manga", manhwa: "Manhwa", manhua: "Manhua" };
const statuses = { ongoing: "Ongoing", completed: "Tamat", hiatus: "Hiatus", cancelled: "Dibatalkan" };
const compact = new Intl.NumberFormat("id-ID", { notation: "compact", maximumFractionDigits: 1 });
const NEW_MS = 3 * 86_400_000;

const detail = cache((provider: ComicSourceProvider, id: string) => provider.getDetail(id));

async function resolve(params: Props["params"]) {
  const key = parseComicKey(decodeURIComponent((await params).id));
  const provider = key && getProvider(key.sourceId);
  if (!key || !provider) notFound();
  return { provider, comicId: key.comicId };
}

export async function generateMetadata({ params }: Props) {
  const { provider, comicId } = await resolve(params);
  const comic = await detail(provider, comicId).catch(() => null);
  return { title: `${comic?.title ?? "Detail komik"} - RisuuMik` };
}

export default async function Page({ params, searchParams }: Props) {
  const { provider, comicId } = await resolve(params);
  const lang = (await searchParams).lang;
  const language: ComicLanguage | undefined = lang === "id" || lang === "en" ? lang : undefined;

  // Semua dimulai bersamaan; detail ditunggu untuk hero, sisanya mengalir lewat Suspense.
  const statsPromise: Promise<ComicStats | undefined> = provider.getStats([comicId]).then((s) => s[comicId], () => undefined);
  // null = gagal dimuat.
  const chapters: Promise<ChapterItem[] | null> = provider.getChapters(comicId, language).catch(() => null);

  let comic: ComicDetail;
  try {
    comic = await detail(provider, comicId);
  } catch (e) {
    if (e instanceof SourceError && (e.status === 404 || e.status === 400)) notFound();
    return <ErrorState message={e instanceof SourceError ? e.message : "Komik gagal dimuat."} />;
  }

  const key = comicKey(provider.id, comicId);
  const meta = [comic.type && types[comic.type], comic.status && statuses[comic.status]].filter(Boolean).join(" / ");
  const languages = comic.languages.filter((l): l is ComicLanguage => l === "id" || l === "en");

  return (
    <article className="mx-auto max-w-2xl space-y-4">
      <TopBar title={comic.title} comicKey={key} />

      <header className="text-center">
        <div className="mx-auto aspect-[3/4] w-40 overflow-hidden rounded-2xl border border-line bg-card shadow-xl shadow-black/50">
          <FadeImage src={comic.cover} alt={`Sampul ${comic.title}`} priority className="size-full" />
        </div>
        <h1 className="mt-3 break-words font-head text-2xl font-extrabold">{comic.title}</h1>
        {meta && <p className="text-sm font-bold text-cyan">{meta}</p>}
      </header>

      <dl className="grid grid-cols-4 gap-2 text-center">
        <Stat label="Rating">
          <Suspense fallback="…"><Rating stats={statsPromise} /></Suspense>
        </Stat>
        <Stat label="Pengikut">
          <Suspense fallback="…"><Follows stats={statsPromise} /></Suspense>
        </Stat>
        <Stat label="Bahasa">{languages.length ? languages.map((l) => l.toUpperCase()).join(" · ") : "—"}</Stat>
        <Stat label="Chapter">
          <Suspense fallback="…">
            <Count chapters={chapters} />
          </Suspense>
        </Stat>
      </dl>

      <ContinueButton sourceId={provider.id} comicId={comicId}>
        <Suspense fallback={<div className="skeleton h-12" />}>
          <StartButton chapters={chapters} sourceId={provider.id} />
        </Suspense>
      </ContinueButton>
      <Shelf sourceId={provider.id} comicId={comicId} title={comic.title} cover={comic.cover} />
      <Synopsis text={comic.description} />

      <InfoTabs
        comments={<Comments comicKey={key} />}
        review={
          <div className="space-y-2">
            <Suspense fallback={<div className="skeleton h-5 w-40" />}>
              <SourceRating stats={statsPromise} name={provider.name} />
            </Suspense>
            <p className="text-mute">Ulasan per komik belum ada. Ulasan untuk RisuuMik ada di Komunitas.</p>
            <Link href="/komunitas" className="font-bold text-cyan">Buka Statistik &amp; Ulasan</Link>
          </div>
        }
      >
        <dl className="space-y-2">
          <Info label="Penulis">{comic.authors.join(", ")}</Info>
          <Info label="Artist">{comic.artists.join(", ")}</Info>
          <Info label="Tahun rilis">{comic.year}</Info>
          <Info label="Sumber">
            {comic.url ? (
              <a href={comic.url} target="_blank" rel="noopener noreferrer" className="text-cyan underline">{provider.name}</a>
            ) : (
              provider.name
            )}
          </Info>
        </dl>
        <ul className="mt-3 flex flex-wrap gap-1.5">
          {comic.genres.map((g) => <li key={g.id} className="rounded-full bg-lift px-2.5 py-1 text-xs">{g.name}</li>)}
        </ul>
      </InfoTabs>

      <section aria-labelledby="chapter">
        <div className="mb-2 flex items-center justify-between gap-2">
          <h2 id="chapter" className="font-head text-lg font-extrabold">
            Daftar Chapter
            <Suspense>
              <Total chapters={chapters} />
            </Suspense>
          </h2>
          <Suspense>
            <Languages chapters={chapters} comicKey={key} available={languages} selected={language} />
          </Suspense>
        </div>
        <Suspense key={language ?? "auto"} fallback={<ChapterSkeleton />}>
          <Chapters chapters={chapters} sourceId={provider.id} />
        </Suspense>
      </section>
    </article>
  );
}

function Stat({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div className="flex min-w-0 flex-col-reverse rounded-xl border border-line bg-card p-2.5 tabular-nums">
      <dt className="text-[11px] text-mute">{label}</dt>
      <dd className="truncate font-bold text-cyan">{children}</dd>
    </div>
  );
}

function Info({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div className="flex gap-3">
      <dt className="w-24 shrink-0 text-mute">{label}</dt>
      <dd className="min-w-0 break-words">{children || "—"}</dd>
    </div>
  );
}

type Stats = { stats: Promise<ComicStats | undefined> };

async function Rating({ stats }: Stats) {
  return <>{(await stats)?.rating?.toFixed(1) ?? "—"}</>;
}

async function Follows({ stats }: Stats) {
  const follows = (await stats)?.follows;
  return <>{follows != null ? compact.format(follows) : "—"}</>;
}

async function SourceRating({ stats, name }: Stats & { name: string }) {
  const rating = (await stats)?.rating;
  return rating != null ? (
    <p>Rating {name}: <b className="text-cyan">{rating.toFixed(1)}</b> / 10</p>
  ) : (
    <p>Rating {name} tidak tersedia.</p>
  );
}

type Chapters = { chapters: Promise<ChapterItem[] | null> };

async function Count({ chapters }: Chapters) {
  const list = await chapters;
  return <>{list ? new Set(list.map((c) => c.number ?? c.id)).size : "—"}</>;
}

async function Total({ chapters }: Chapters) {
  const list = await chapters;
  return list ? <span className="ml-2 text-sm font-normal text-mute">{list.length}</span> : null;
}

/** Tanpa pilihan di URL, tandai bahasa yang memang sedang tampil. */
async function Languages({ chapters, comicKey, available, selected }: Chapters & { comicKey: string; available: ComicLanguage[]; selected?: ComicLanguage }) {
  const active = selected ?? (await chapters)?.[0]?.language;
  return (
    <nav aria-label="Bahasa chapter" className="flex gap-1">
      {(["id", "en"] as const).filter((l) => available.includes(l)).map((l) => (
        <Link key={l} href={`/komik/${comicKey}?lang=${l}`} replace scroll={false} aria-current={active === l ? "true" : undefined}
          className={`press rounded-full px-3 py-1.5 text-xs font-bold ${active === l ? "bg-blue" : "bg-lift text-mute"}`}>
          {l.toUpperCase()}
        </Link>
      ))}
    </nav>
  );
}

async function StartButton({ chapters, sourceId }: Chapters & { sourceId: string }) {
  const list = await chapters;
  const first = [...(list ?? [])].reverse().find((c) => !c.externalUrl) ?? list?.at(-1);
  if (!first) return <button type="button" className="btn w-full" disabled>Mulai baca</button>;
  return <Link href={`/baca/${sourceId}:${first.id}`} prefetch={false} className="btn w-full">Mulai baca</Link>;
}

async function Chapters({ chapters, sourceId }: Chapters & { sourceId: string }) {
  const list = await chapters;
  if (!list) return <ErrorState message="Daftar chapter gagal dimuat. Sumber mungkin membatasi permintaan atau jaringan terganggu." />;
  if (!list.length) return <p className="panel text-center text-sm text-mute">Komik ini belum punya chapter dalam bahasa ini.</p>;
  const now = Date.now();
  const rows: ChapterRow[] = list.map((c) => ({
    id: c.id,
    label: chapterLabel(c),
    title: c.number === null || c.title === `Chapter ${c.number}` ? "" : c.title,
    meta: [c.language.toUpperCase(), c.group].filter(Boolean).join(" • "),
    time: relativeTime(c.publishedAt, now),
    isNew: !!c.publishedAt && now - Date.parse(c.publishedAt) < NEW_MS,
    external: !!c.externalUrl,
  }));
  return <ChapterList sourceId={sourceId} rows={rows} />;
}

const ChapterSkeleton = () => (
  <div className="space-y-2" role="status" aria-label="Memuat chapter">
    {Array.from({ length: 5 }, (_, i) => <div key={i} className="skeleton h-16 rounded-2xl" />)}
  </div>
);

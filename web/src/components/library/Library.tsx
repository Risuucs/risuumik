"use client";
import { ScrollReveal } from "@/components/ScrollReveal";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { Guest } from "@/components/auth/Guest";
import { Cover } from "@/components/library/Cover";
import { LibraryBody } from "@/components/library/Skeleton";
import { SegmentTabs } from "@/components/SegmentTabs";
import { categories, chapterName, displayCover, type Category, type ComicRef, type HistoryRow } from "@/lib/library";
import { useLibrary, type Favorite } from "@/lib/libraryCache";
import { KOMGA_ID, komgaImage } from "@/lib/sources/images";
import { relativeTime } from "@/lib/time";
import { useUser } from "@/lib/useUser";

const tabs = [["bookmark", "Bookmark"], ["riwayat", "Riwayat"], ["status", "Status Baca"]] as const;
type Tab = (typeof tabs)[number][0];

/** Ganti tab hanya mengubah alamat di peramban; server tidak dirender ulang. */
const go = (query: string) => window.history.replaceState(null, "", `/pustaka?${query}`);

/** `sources`: ID sumber yang aktif di web. */
export function Library({ sources }: { sources: string[] }) {
  const q = useSearchParams();
  const tab: Tab = tabs.find(([id]) => id === q.get("tab"))?.[0] ?? "bookmark";
  const wanted = q.get("status");
  const status: Category = wanted && Object.hasOwn(categories, wanted) ? (wanted as Category) : "reading";
  const user = useUser();
  const { data, failed, reload } = useLibrary(user === undefined ? undefined : (user?.id ?? null), tab);

  const onWeb = (id: string) => sources.includes(id);
  const coverOf = (r: ComicRef) =>
    displayCover(r.cover_url) ?? (r.source_id === "komga" && onWeb("komga") && KOMGA_ID.test(r.comic_slug) ? komgaImage(`series/${r.comic_slug}/thumbnail`) : null);
  const part = tab === "riwayat" ? "history" : "favorites";

  let body: React.ReactNode;
  if (user === null) {
    body = <Guest title="Masuk untuk melihat pustaka" text="Bookmark dan riwayat bacamu tersinkron dengan aplikasi." next={`/pustaka?tab=${tab}`} />;
  } else if (!data[part]) {
    body = failed[part] ? (
      <div role="alert" className="panel text-center">
        <p className="mb-3 text-mute">{part === "history" ? "Riwayat gagal dimuat." : "Pustaka gagal dimuat."}</p>
        <button type="button" className="btn" onClick={reload}>Coba Lagi</button>
      </div>
    ) : (
      <LibraryBody tab={tab} />
    );
  } else if (tab === "riwayat") {
    body = <History rows={data.history!} onWeb={onWeb} coverOf={coverOf} />;
  } else {
    const rows = data.favorites!;
    body = tab === "bookmark" ? (
      <Grid rows={rows} empty="Belum ada bookmark." onWeb={onWeb} coverOf={coverOf} />
    ) : (
      <>
        <div role="group" aria-label="Status" className="mb-3 flex gap-2 overflow-x-auto">
          {(Object.keys(categories) as Category[]).map((c) => (
            <button key={c} type="button" aria-pressed={status === c} onClick={() => go(`tab=status&status=${c}`)}
              className={`press shrink-0 rounded-full px-3 py-1.5 text-xs font-bold ${status === c ? "bg-blue" : "bg-lift text-mute"}`}>
              {categories[c]} ({rows.filter((r) => r.category === c).length})
            </button>
          ))}
        </div>
        <Grid rows={rows.filter((r) => r.category === status)} empty="Belum ada komik di status ini." onWeb={onWeb} coverOf={coverOf} />
      </>
    );
  }

  return (
    <>
      <SegmentTabs label="Pustaka" active={tab} onSelect={(id) => go(`tab=${id}`)}
        tabs={tabs.map(([id, label]) => ({ id, label, href: `/pustaka?tab=${id}` }))} />
      {body}
    </>
  );
}

function Empty({ text }: { text: string }) {
  return (
    <div className="panel text-center">
      <p className="mb-3 text-sm text-mute">{text}</p>
      <Link href="/komik" className="btn">Cari Komik</Link>
    </div>
  );
}

const Elsewhere = () => <span className="text-[11px] text-dim">Sumber tidak aktif di web</span>;

interface Helpers { onWeb: (sourceId: string) => boolean; coverOf: (r: ComicRef) => string | null }

function Grid({ rows, empty, onWeb, coverOf }: Helpers & { rows: Favorite[]; empty: string }) {
  if (!rows.length) return <Empty text={empty} />;
  return (
    <ul className="grid grid-cols-3 gap-3 sm:grid-cols-4 lg:grid-cols-5">
      {rows.map((r, i) => {
        const card = (
          <>
            <Cover src={coverOf(r)} className="aspect-[3/4] w-full" />
            <p className="mt-1 line-clamp-2 text-xs font-bold">{r.comic_title}</p>
          </>
        );
        return (
          <ScrollReveal as="li" index={i % 5} key={`${r.source_id}:${r.comic_slug}`} className="min-w-0">
            {onWeb(r.source_id) ? (
              <Link href={`/komik/${r.source_id}:${r.comic_slug}`} className="lift block rounded-lg">{card}</Link>
            ) : (
              <div>{card}<Elsewhere /></div>
            )}
          </ScrollReveal>
        );
      })}
    </ul>
  );
}

function History({ rows, onWeb, coverOf }: Helpers & { rows: HistoryRow[] }) {
  if (!rows.length) return <Empty text="Belum ada riwayat baca." />;
  return (
    <ul className="grid gap-2 md:grid-cols-2">
      {rows.map((r, i) => {
        const card = (
          <>
            <Cover src={coverOf(r)} className="h-20 w-14 shrink-0" />
            <div className="min-w-0 flex-1">
              <p className="truncate font-bold">{r.comic_title}</p>
              <p className="truncate text-xs text-cyan">
                {chapterName(r)}{r.total_pages > 0 && ` • Hal ${Math.min(r.last_page + 1, r.total_pages)}/${r.total_pages}`}
              </p>
              <p className="text-xs text-mute">{relativeTime(r.read_at)}</p>
              {!onWeb(r.source_id) && <Elsewhere />}
            </div>
          </>
        );
        const box = "flex gap-3 rounded-2xl border border-line bg-card p-3";
        return (
          <ScrollReveal as="li" index={i % 2} key={`${r.source_id}:${r.comic_slug}`} className="min-w-0">
            {onWeb(r.source_id) ? (
              <Link href={`/baca/${r.source_id}:${r.chapter_slug}`} prefetch={false} className={`lift ${box} hover:border-cyan`}>{card}</Link>
            ) : (
              <div className={box}>{card}</div>
            )}
          </ScrollReveal>
        );
      })}
    </ul>
  );
}

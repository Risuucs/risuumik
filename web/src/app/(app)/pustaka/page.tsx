import Link from "next/link";
import { Guest } from "@/components/auth/Guest";
import { ErrorState } from "@/components/States";
import { Cover } from "@/components/library/Cover";
import { categories, chapterName, displayCover, latestPerComic, type Category, type ComicRef, type HistoryRow } from "@/lib/library";
import { getProvider } from "@/lib/sources/registry";
import { session } from "@/lib/supabase/server";
import { relativeTime } from "@/lib/time";

export const metadata = { title: "Pustaka - RisuuMik" };

const tabs = [["bookmark", "Bookmark"], ["riwayat", "Riwayat"], ["status", "Status Baca"]] as const;
type Favorite = ComicRef & { category: Category };
type Search = Promise<{ tab?: string | string[]; status?: string | string[] }>;

export default async function Page({ searchParams }: { searchParams: Search }) {
  const q = await searchParams;
  const tab = tabs.find(([id]) => id === q.tab)?.[0] ?? "bookmark";
  const status: Category = typeof q.status === "string" && Object.hasOwn(categories, q.status) ? (q.status as Category) : "reading";
  const { sb, user } = await session();

  let body: React.ReactNode;
  if (!sb || !user) {
    body = <Guest title="Masuk untuk melihat pustaka" text="Bookmark dan riwayat bacamu tersinkron dengan aplikasi." next={`/pustaka?tab=${tab}`} />;
  } else if (tab === "riwayat") {
    const { data, error } = await sb.from("reading_history")
      .select("source_id, comic_slug, comic_title, cover_url, chapter_slug, chapter_number, chapter_title, last_page, total_pages, read_at")
      .eq("user_id", user.id).order("read_at", { ascending: false }).limit(200);
    body = error ? <ErrorState message="Riwayat gagal dimuat." /> : <History rows={latestPerComic(data as HistoryRow[])} />;
  } else {
    const { data, error } = await sb.from("user_favorites")
      .select("source_id, comic_slug, comic_title, cover_url, category")
      .eq("user_id", user.id).order("updated_at", { ascending: false });
    if (error) body = <ErrorState message="Pustaka gagal dimuat." />;
    else {
      const rows = data as Favorite[];
      body = tab === "bookmark" ? (
        <Grid rows={rows} empty="Belum ada bookmark." />
      ) : (
        <>
          <nav aria-label="Status" className="mb-3 flex gap-2 overflow-x-auto">
            {(Object.keys(categories) as Category[]).map((c) => (
              <Link key={c} href={`/pustaka?tab=status&status=${c}`} replace aria-current={status === c ? "page" : undefined}
                className={`shrink-0 rounded-full px-3 py-1.5 text-xs font-bold ${status === c ? "bg-blue" : "bg-lift text-mute"}`}>
                {categories[c]} ({rows.filter((r) => r.category === c).length})
              </Link>
            ))}
          </nav>
          <Grid rows={rows.filter((r) => r.category === status)} empty="Belum ada komik di status ini." />
        </>
      );
    }
  }

  return (
    <>
      <h1 className="mb-3 font-head text-2xl font-extrabold">Pustaka</h1>
      <nav aria-label="Pustaka" className="mb-4 grid grid-cols-3 gap-1 rounded-xl bg-card p-1">
        {tabs.map(([id, label]) => (
          <Link key={id} href={`/pustaka?tab=${id}`} replace aria-current={tab === id ? "page" : undefined}
            className={`rounded-lg py-2 text-center text-sm font-bold ${tab === id ? "bg-blue" : "text-mute"}`}>
            {label}
          </Link>
        ))}
      </nav>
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
const onWeb = (sourceId: string) => !!getProvider(sourceId);
const coverOf = (r: ComicRef) => displayCover(r.cover_url) ?? getProvider(r.source_id)?.coverFor(r.comic_slug) ?? null;

function Grid({ rows, empty }: { rows: Favorite[]; empty: string }) {
  if (!rows.length) return <Empty text={empty} />;
  return (
    <ul className="grid grid-cols-3 gap-3 sm:grid-cols-4 lg:grid-cols-5">
      {rows.map((r) => {
        const card = (
          <>
            <Cover src={coverOf(r)} className="aspect-[3/4] w-full" />
            <p className="mt-1 line-clamp-2 text-xs font-bold">{r.comic_title}</p>
          </>
        );
        return (
          <li key={`${r.source_id}:${r.comic_slug}`} className="min-w-0">
            {onWeb(r.source_id) ? (
              <Link href={`/komik/${r.source_id}:${r.comic_slug}`} className="block">{card}</Link>
            ) : (
              <div>{card}<Elsewhere /></div>
            )}
          </li>
        );
      })}
    </ul>
  );
}

function History({ rows }: { rows: HistoryRow[] }) {
  if (!rows.length) return <Empty text="Belum ada riwayat baca." />;
  return (
    <ul className="grid gap-2 md:grid-cols-2">
      {rows.map((r) => {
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
        const box = "flex gap-3 rounded-xl border border-line bg-card p-3";
        return (
          <li key={`${r.source_id}:${r.comic_slug}`} className="min-w-0">
            {onWeb(r.source_id) ? (
              <Link href={`/baca/${r.source_id}:${r.chapter_slug}`} prefetch={false} className={`${box} hover:border-cyan`}>{card}</Link>
            ) : (
              <div className={box}>{card}</div>
            )}
          </li>
        );
      })}
    </ul>
  );
}

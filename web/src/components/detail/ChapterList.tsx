"use client";
import Link from "next/link";
import { useState } from "react";
import { ArrowDownUp, ExternalLink, Search } from "lucide-react";

export interface ChapterRow {
  id: string;
  label: string;
  /** Judul tambahan bila berbeda dari label. */
  title: string;
  meta: string;
  time: string;
  isNew: boolean;
  external: boolean;
}

const STEP = 50;

/** `rows` berurutan terbaru dulu. Dirender bertahap agar ribuan chapter tidak membuat macet. */
export function ChapterList({ sourceId, rows }: { sourceId: string; rows: ChapterRow[] }) {
  const [query, setQuery] = useState("");
  const [oldest, setOldest] = useState(false);
  const [shown, setShown] = useState(STEP);
  const q = query.trim().toLowerCase();
  const found = q ? rows.filter((r) => `${r.label} ${r.title}`.toLowerCase().includes(q)) : rows;
  const list = oldest ? [...found].reverse() : found;

  return (
    <div>
      <div className="flex gap-2">
        <label className="flex min-w-0 flex-1 items-center gap-2 rounded-xl border border-line bg-card px-3 focus-within:border-cyan">
          <Search size={16} className="shrink-0 text-dim" />
          <input type="search" value={query} onChange={(e) => { setQuery(e.target.value); setShown(STEP); }}
            placeholder="Cari chapter..." aria-label="Cari chapter" className="w-full bg-transparent py-2.5 text-sm outline-none placeholder:text-dim" />
        </label>
        <button type="button" onClick={() => { setOldest(!oldest); setShown(STEP); }}
          className="press flex shrink-0 items-center gap-1.5 rounded-xl border border-line bg-card px-3 text-sm font-bold">
          <ArrowDownUp size={16} />{oldest ? "Terlama" : "Terbaru"}
        </button>
      </div>
      {!list.length && <p className="panel mt-2 text-center text-sm text-mute">Chapter tidak ditemukan.</p>}
      <ul className="stagger mt-2 space-y-2">
        {list.slice(0, shown).map((r) => (
          <li key={r.id} className="enter">
            <Link href={`/baca/${sourceId}:${r.id}`} prefetch={false} className="lift flex items-center gap-3 rounded-2xl border border-line bg-card p-3 hover:border-cyan">
              <div className="min-w-0 flex-1">
                <p className="flex items-center gap-2 text-sm font-bold">
                  <span className="truncate">{r.label}{r.title && <span className="font-normal text-mute"> · {r.title}</span>}</span>
                  {r.isNew && <span className="shrink-0 rounded bg-blue px-1.5 text-[10px]">Baru</span>}
                </p>
                <p className="truncate text-xs text-mute">{[r.time, r.meta].filter(Boolean).join(" • ")}</p>
              </div>
              {r.external && <ExternalLink size={16} className="shrink-0 text-cyan" aria-label="Situs resmi" />}
            </Link>
          </li>
        ))}
      </ul>
      {list.length > shown && (
        <button type="button" className="btn mt-3 w-full" onClick={() => setShown(shown + STEP)}>
          Muat Lebih Banyak ({list.length - shown})
        </button>
      )}
    </div>
  );
}

"use client";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, useTransition } from "react";
import { Search as SearchIcon, SlidersHorizontal, X } from "lucide-react";
import { searchHref, sortLabels, type Search } from "@/lib/search";
import type { ComicSort, Genre } from "@/lib/sources/types";

const DEBOUNCE_MS = 500;

type Draft = Pick<Search, "genres" | "status" | "type" | "language" | "sources">;
const empty: Draft = { genres: [], status: "", type: "", language: "", sources: [] };

export function ExploreControls({ search, genres, sources }: {
  search: Search;
  genres: Genre[];
  sources: { id: string; name: string }[];
}) {
  const router = useRouter();
  const [busy, start] = useTransition();
  const [text, setText] = useState(search.q);
  const [draft, setDraft] = useState<Draft>(search);
  const dialog = useRef<HTMLDialogElement>(null);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const sent = useRef(search.q.trim());

  // Ikuti URL (tombol kembali), tanpa menimpa ketikan yang sedang berjalan.
  useEffect(() => {
    if (search.q !== sent.current) {
      sent.current = search.q;
      setText(search.q);
    }
  }, [search.q]);
  useEffect(() => () => clearTimeout(timer.current), []);

  function go(changes: Partial<Search>) {
    clearTimeout(timer.current);
    const next = { ...search, q: text, page: 1, ...changes };
    sent.current = next.q.trim();
    start(() => router.replace(searchHref(next), { scroll: false }));
  }

  function type(value: string) {
    setText(value);
    clearTimeout(timer.current);
    // Urutan "relevansi" hanya berlaku saat ada kata kunci.
    timer.current = setTimeout(() => go({ q: value, sort: "" }), DEBOUNCE_MS);
  }

  const active = search.genres.length + [search.status, search.type, search.language].filter(Boolean).length + search.sources.length;
  const toggle = (values: string[], v: string) => (values.includes(v) ? values.filter((x) => x !== v) : [...values, v]);
  const chip = (on: boolean) => `rounded-full px-3 py-1.5 text-sm font-bold ${on ? "bg-blue text-white" : "bg-lift text-mute"}`;

  function group<T extends string>(label: string, value: T | "", options: [T, string][], set: (v: T | "") => void) {
    return (
      <fieldset>
        <legend className="mb-2 font-bold">{label}</legend>
        <div className="flex flex-wrap gap-2">
          {[["", "Semua"] as [T | "", string], ...options].map(([v, name]) => (
            <button key={v} type="button" aria-pressed={value === v} className={chip(value === v)} onClick={() => set(v)}>{name}</button>
          ))}
        </div>
      </fieldset>
    );
  }

  return (
    <div className="mb-4 space-y-3" aria-busy={busy}>
      <div className="flex gap-2">
        <button type="button" className="flex items-center gap-2 rounded-xl border border-line bg-card px-4 py-2 text-sm font-bold"
          onClick={() => {
            setDraft(search);
            dialog.current?.showModal();
          }}>
          <SlidersHorizontal size={16} />Filter{active > 0 && <span className="rounded-full bg-blue px-1.5 text-xs">{active}</span>}
        </button>
        <select aria-label="Urutkan" className="rounded-xl border border-line bg-card px-3 py-2 text-sm font-bold"
          value={search.sort || (search.q ? "relevance" : "latest")}
          onChange={(e) => go({ sort: e.target.value as ComicSort })}>
          {search.q && <option value="relevance">Paling relevan</option>}
          {sortLabels.map(([v, name]) => <option key={v} value={v}>{name}</option>)}
        </select>
      </div>

      <form role="search" className="relative" onSubmit={(e) => { e.preventDefault(); go({ sort: "" }); }}>
        <SearchIcon size={18} className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-dim" />
        <input value={text} onChange={(e) => type(e.target.value)} maxLength={100} aria-label="Cari judul komik" placeholder="Cari judul komik..."
          className="w-full rounded-xl border border-line bg-card py-3 pl-10 pr-11 placeholder:text-dim focus:border-cyan focus:outline-none" />
        {text && (
          <button type="button" aria-label="Hapus pencarian" className="absolute right-1 top-1/2 grid size-10 -translate-y-1/2 place-items-center text-mute"
            onClick={() => { setText(""); go({ q: "", sort: "" }); }}>
            <X size={18} />
          </button>
        )}
      </form>

      <dialog ref={dialog} aria-label="Filter komik"
        className="m-0 !mt-auto max-h-[85dvh] w-full max-w-none overflow-y-auto rounded-t-2xl border border-line bg-card p-5 text-ink backdrop:bg-black/60 sm:!m-auto sm:max-w-lg sm:rounded-2xl">
        <div className="space-y-5">
          <div className="flex items-center justify-between">
            <h2 className="font-head text-xl font-extrabold">Filter</h2>
            <button type="button" aria-label="Tutup" onClick={() => dialog.current?.close()}><X /></button>
          </div>
          {group("Tipe", draft.type, [["manga", "Manga"], ["manhwa", "Manhwa"], ["manhua", "Manhua"]], (type) => setDraft({ ...draft, type }))}
          {group("Status", draft.status as "ongoing" | "completed" | "", [["ongoing", "Ongoing"], ["completed", "Tamat"]], (status) => setDraft({ ...draft, status }))}
          {group("Bahasa", draft.language, [["id", "Indonesia"], ["en", "Inggris"]], (language) => setDraft({ ...draft, language }))}
          <fieldset>
            <legend className="mb-2 font-bold">Sumber aktif</legend>
            <div className="flex flex-wrap gap-2">
              {sources.map((s) => {
                const on = !draft.sources.length || draft.sources.includes(s.id);
                return (
                  <button key={s.id} type="button" aria-pressed={on} className={chip(on)} disabled={sources.length === 1}
                    onClick={() => setDraft({ ...draft, sources: toggle(draft.sources, s.id) })}>{s.name}</button>
                );
              })}
            </div>
          </fieldset>
          {genres.length > 0 && (
            <fieldset>
              <legend className="mb-2 font-bold">Genre</legend>
              <div className="flex flex-wrap gap-2">
                {genres.map((g) => (
                  <button key={g.id} type="button" aria-pressed={draft.genres.includes(g.id)} className={chip(draft.genres.includes(g.id))}
                    onClick={() => setDraft({ ...draft, genres: toggle(draft.genres, g.id) })}>{g.name}</button>
                ))}
              </div>
            </fieldset>
          )}
          <div className="sticky -bottom-5 -mx-5 flex gap-2 border-t border-line bg-card p-5">
            <button type="button" className="flex-1 rounded-lg bg-lift px-4 py-3 font-bold" onClick={() => setDraft(empty)}>Reset</button>
            <button type="button" className="btn flex-1" onClick={() => { dialog.current?.close(); go(draft); }}>Terapkan</button>
          </div>
        </div>
      </dialog>
    </div>
  );
}

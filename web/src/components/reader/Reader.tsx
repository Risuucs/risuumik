"use client";
import { useRouter } from "next/navigation";
import { useCallback, useEffect, useRef, useState } from "react";
import { ArrowLeft, ChevronLeft, ChevronRight, Settings } from "lucide-react";
import { PageImage } from "./PageImage";
import { useProgress, type ReadingProgress } from "@/lib/progress";
import { load, save } from "@/lib/storage";

export interface ReaderChapter { id: string; label: string }
interface Props {
  sourceId: string;
  comicId: string;
  chapterId: string;
  comicTitle: string;
  label: string;
  pages: string[];
  saverPages: string[];
  /** Kosong bila daftar chapter gagal dimuat. */
  chapters: ReaderChapter[];
  prevId: string | null;
  nextId: string | null;
  onProgressChange?: (progress: ReadingProgress) => void;
  /** Halaman terakhir tercapai dengan membaca (bukan lewat slider). */
  onFinish?: () => void;
  /** Posisi tersimpan; boleh datang belakangan. */
  initialPage?: number;
}

interface Prefs { mode: "scroll" | "paged"; saver: boolean; wide: boolean }
const defaults: Prefs = { mode: "scroll", saver: false, wide: false };

export function Reader({ sourceId, comicId, chapterId, comicTitle, label, pages, saverPages, chapters, prevId, nextId, onProgressChange, onFinish, initialPage }: Props) {
  const router = useRouter();
  const [prefs, setPrefs] = useState<Prefs>(defaults);
  const [bars, setBars] = useState(true);
  const [settings, setSettings] = useState(false);
  const [page, setPage] = useState(1);
  const strip = useRef<HTMLDivElement>(null);
  const sliding = useRef(false);
  const resumed = useRef(false);
  const images = prefs.saver && saverPages.length === pages.length ? saverPages : pages;
  const total = images.length;
  const paged = prefs.mode === "paged";

  useEffect(() => setPrefs({ ...defaults, ...load<Partial<Prefs>>("reader", {}) }), []);
  useProgress({ sourceId, comicId, chapterId, page, total }, onProgressChange);

  const open = useCallback(
    (id: string | null) => id && router.replace(`/baca/${sourceId}:${id}`),
    [router, sourceId],
  );

  const goTo = useCallback(
    (n: number) => {
      const target = Math.min(total, Math.max(1, n));
      setPage(target);
      if (paged) window.scrollTo(0, 0);
      else strip.current?.children[target - 1]?.scrollIntoView();
    },
    [paged, total],
  );

  // Loncat sekali ke posisi tersimpan, kecuali pembaca sudah bergerak sendiri.
  useEffect(() => {
    if (!initialPage || resumed.current) return;
    resumed.current = true;
    if (page === 1 && initialPage > 1) {
      sliding.current = true;
      goTo(initialPage);
    }
  }, [initialPage, page, goTo]);

  useEffect(() => {
    if (total > 1 && page === total && !sliding.current) onFinish?.();
  }, [page, total, onFinish]);

  /** Maju atau mundur satu halaman; di ujung pindah chapter. */
  const step = useCallback(
    (by: 1 | -1) => {
      if (page + by < 1) open(prevId);
      else if (page + by > total) open(nextId);
      else {
        sliding.current = false;
        goTo(page + by);
      }
    },
    [page, total, prevId, nextId, open, goTo],
  );

  const setPref = (change: Partial<Prefs>) => {
    const next = { ...prefs, ...change };
    setPrefs(next);
    save("reader", next);
    // Pertahankan halaman saat ganti mode.
    if (change.mode === "scroll") requestAnimationFrame(() => strip.current?.children[page - 1]?.scrollIntoView());
  };

  // Mode gulir: halaman aktif = yang melewati tengah layar.
  useEffect(() => {
    if (paged) return;
    let frame = 0;
    const measure = () => {
      frame = 0;
      const items = strip.current?.children;
      if (!items) return;
      const middle = window.innerHeight / 2;
      let low = 0;
      let high = items.length - 1;
      while (low < high) {
        const mid = Math.ceil((low + high) / 2);
        if (items[mid].getBoundingClientRect().top <= middle) low = mid;
        else high = mid - 1;
      }
      setPage(low + 1);
    };
    const onScroll = () => {
      frame ||= requestAnimationFrame(measure);
    };
    const byHand = () => {
      sliding.current = false;
    };
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("wheel", byHand, { passive: true });
    window.addEventListener("touchmove", byHand, { passive: true });
    return () => {
      window.removeEventListener("wheel", byHand);
      window.removeEventListener("touchmove", byHand);
      window.removeEventListener("scroll", onScroll);
      cancelAnimationFrame(frame);
    };
  }, [paged]);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.altKey || e.ctrlKey || e.metaKey || e.repeat) return;
      if (e.target instanceof HTMLInputElement || e.target instanceof HTMLSelectElement) return;
      const by = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
      if (!by) return;
      e.preventDefault();
      if (paged) step(by);
      else open(by > 0 ? nextId : prevId);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [paged, step, open, prevId, nextId]);

  function tap(e: React.MouseEvent) {
    if (paged) {
      const x = e.clientX / window.innerWidth;
      if (x < 0.3) return step(-1);
      if (x > 0.7) return step(1);
    }
    setSettings(false);
    setBars((b) => !b);
  }

  const detailHref = `/komik/${sourceId}:${comicId}`;
  const backToDetail = useCallback(() => {
    try {
      window.sessionStorage.setItem("risuumik:from-reader", `${sourceId}:${comicId}`);
    } catch {
      // Abaikan bila sessionStorage tidak tersedia.
    }
    router.replace(detailHref);
  }, [comicId, detailHref, router, sourceId]);

  const width = prefs.wide ? "max-w-5xl" : "max-w-3xl";
  const icon = "grid size-11 shrink-0 place-items-center rounded-full hover:bg-lift disabled:opacity-30";
  const choice = (on: boolean) => `flex-1 rounded-xl px-2 py-2 text-xs font-bold ${on ? "bg-blue" : "bg-lift text-mute"}`;

  return (
    <div className="min-h-dvh bg-black">
      <header inert={!bars} className={`fixed inset-x-0 top-0 z-20 border-b border-line bg-bg/95 pt-[env(safe-area-inset-top)] motion-safe:transition-transform motion-safe:duration-200 ${bars ? "" : "-translate-y-full"}`}>
          <div className="mx-auto flex h-14 max-w-3xl items-center gap-2 px-2">
            <button type="button" onClick={backToDetail} aria-label="Kembali ke detail komik" className={icon}><ArrowLeft size={22} /></button>
            <div className="min-w-0">
              <p className="truncate text-sm font-bold">{comicTitle}</p>
              <h1 className="truncate text-xs text-cyan">{label}</h1>
            </div>
          </div>
      </header>

      <div onClick={tap} className={`mx-auto ${width} ${paged ? "grid min-h-dvh place-items-center" : ""}`}>
        {paged ? (
          <>
            <PageImage key={images[page - 1]} src={images[page - 1]} number={page} eager fit="max-h-dvh max-w-full" />
            {/* Halaman berikutnya diambil lebih dulu. */}
            {images[page] && <link rel="preload" as="image" href={images[page]} />}
          </>
        ) : (
          <div ref={strip} className="flex flex-col">
            {images.map((src, i) => (
              <div key={src}>
                <PageImage src={src} number={i + 1} eager={i < 3} fit="w-full" />
              </div>
            ))}
          </div>
        )}
      </div>

      {!paged && (
        <div className="mx-auto max-w-3xl space-y-3 px-4 pb-40 pt-8 text-center">
          <p className="text-sm text-mute">Akhir {label}</p>
          {nextId ? (
            <button type="button" className="btn w-full" onClick={() => open(nextId)}>Chapter berikutnya</button>
          ) : (
            <button type="button" onClick={backToDetail} className="btn w-full">Kembali ke detail</button>
          )}
          <button type="button" className="text-sm text-cyan underline" onClick={() => router.refresh()}>Banyak gambar gagal? Muat ulang chapter</button>
        </div>
      )}

      <footer inert={!bars} className={`fixed inset-x-0 bottom-0 z-20 border-t border-line bg-bg/95 pb-[env(safe-area-inset-bottom)] motion-safe:transition-transform motion-safe:duration-200 ${bars ? "" : "translate-y-full"}`}>
          <div className="mx-auto max-w-3xl space-y-1 px-2 py-2">
            {settings && (
              <div className="pop space-y-2 rounded-2xl border border-line bg-card p-3">
                <div role="group" aria-label="Mode baca" className="flex gap-2">
                  <button type="button" aria-pressed={!paged} className={choice(!paged)} onClick={() => setPref({ mode: "scroll" })}>Gulir vertikal</button>
                  <button type="button" aria-pressed={paged} className={choice(paged)} onClick={() => setPref({ mode: "paged" })}>Per halaman</button>
                </div>
                <div className="flex gap-2">
                  <button type="button" aria-pressed={prefs.saver} className={choice(prefs.saver)} onClick={() => setPref({ saver: !prefs.saver })}>Hemat data</button>
                  <button type="button" aria-pressed={prefs.wide} className={`${choice(prefs.wide)} hidden md:block`} onClick={() => setPref({ wide: !prefs.wide })}>Gambar lebar</button>
                </div>
              </div>
            )}
            <div className="flex items-center gap-3 px-2">
              <input type="range" min={1} max={total} value={page} onChange={(e) => { sliding.current = true; goTo(Number(e.target.value)); }} aria-label="Halaman" className="w-full accent-blue" />
              <span className="shrink-0 text-xs tabular-nums text-mute">{page}/{total}</span>
            </div>
            <div className="flex items-center gap-1">
              <button type="button" className={icon} disabled={!prevId} onClick={() => open(prevId)} aria-label="Chapter sebelumnya"><ChevronLeft size={22} /></button>
              <select aria-label="Pilih chapter" value={chapterId} onChange={(e) => open(e.target.value)} disabled={!chapters.length}
                className="min-w-0 flex-1 rounded-xl border border-line bg-card px-2 py-2.5 text-sm font-bold disabled:opacity-50">
                {!chapters.some((c) => c.id === chapterId) && <option value={chapterId}>{label}</option>}
                {chapters.map((c) => <option key={c.id} value={c.id}>{c.label}</option>)}
              </select>
              <button type="button" className={icon} disabled={!nextId} onClick={() => open(nextId)} aria-label="Chapter berikutnya"><ChevronRight size={22} /></button>
              <button type="button" className={icon} aria-label="Pengaturan baca" aria-expanded={settings} onClick={() => setSettings(!settings)}><Settings size={20} /></button>
            </div>
          </div>
      </footer>
    </div>
  );
}

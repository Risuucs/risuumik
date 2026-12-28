"use client";
import { useEffect, useRef, useState } from "react";
import { ChevronDown } from "lucide-react";
import { TitleBadge } from "@/components/TitleBadge";
import {
  EXP_CHAPTER, EXP_COMMENT, EXP_PER_LEVEL, EXP_WEB_REVIEW, levelFor, MAX_LEVEL, nextTitle, TITLE_LIST, titleFor,
} from "@/lib/level";

const num = (n: number) => n.toLocaleString("id-ID");

type Props = { avatar: React.ReactNode; username: string; handle: string; exp: number; developer: boolean };

/** Baris identitas Profil beserta panel daftar gelar yang bisa dibuka. */
export function TitleInfoToggle({ avatar, username, handle, exp, developer }: Props) {
  const [open, setOpen] = useState(false);
  const button = useRef<HTMLButtonElement>(null);
  const level = levelFor(exp);
  const current = titleFor(level);
  const next = nextTitle(exp);

  useEffect(() => {
    if (!open) return;
    function close(e: KeyboardEvent) {
      if (e.key !== "Escape") return;
      setOpen(false);
      button.current?.focus();
    }
    document.addEventListener("keydown", close);
    return () => document.removeEventListener("keydown", close);
  }, [open]);

  return (
    <>
      <div className="flex items-center gap-4">
        {avatar}
        <div className="min-w-0 flex-1">
          <div className="flex min-w-0 flex-wrap items-center gap-x-2">
            <p className="line-clamp-2 min-w-0 max-w-full break-words font-head text-xl font-extrabold">{username}</p>
            <button ref={button} type="button" onClick={() => setOpen(!open)} aria-expanded={open} aria-controls="daftar-gelar"
              aria-label={`Gelar ${titleFor(level, developer)}. Lihat daftar gelar dan cara mendapatkannya`}
              className="inline-flex h-10 shrink-0 items-center gap-1.5 rounded-full px-1 hover:bg-lift active:bg-lift focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan">
              <TitleBadge size="md" level={level} developer={developer} />
              <span className="grid size-7 place-items-center rounded-full border border-line bg-lift text-mute">
                <ChevronDown size={16} aria-hidden className={`motion-safe:transition-transform motion-safe:duration-200 ${open ? "rotate-180" : ""}`} />
              </span>
            </button>
          </div>
          <p className="break-words text-sm text-mute">{handle}</p>
        </div>
      </div>

      {/* Baris grid 0fr ke 1fr: tinggi beranimasi tanpa mengukur isi. */}
      <div id="daftar-gelar" inert={!open}
        className={`grid motion-safe:transition-[grid-template-rows,visibility] motion-safe:duration-200 ${open ? "visible grid-rows-[1fr]" : "invisible grid-rows-[0fr]"}`}>
        <div className="min-h-0 overflow-hidden">
          <div className="mt-4 rounded-2xl border border-line bg-lift p-3">
            <h2 className="font-head text-base font-bold">Daftar gelar</h2>
            <p className="mt-0.5 text-xs text-cyan">
              {next ? `${next.levels} level lagi (${num(next.exp)} EXP) ke ${next.title}` : "Gelar tertinggi sudah tercapai"}
            </p>
            <ul className="mt-2 grid gap-1.5 tabular-nums sm:grid-cols-2">
              <Row developer mark={developer ? "Aktif (Override)" : null} detail="Tim RisuuMik" sub="Bukan dari EXP" />
              {TITLE_LIST.map((t) => (
                <Row key={t.title} level={t.minLevel}
                  mark={t.title !== current ? null : developer ? "Peringkat level kamu" : "Saat ini"}
                  detail={t.minLevel === t.maxLevel ? `Lv ${t.minLevel}` : `Lv ${t.minLevel}–${t.maxLevel}`}
                  sub={`mulai ${num(t.minExp)} EXP`} />
              ))}
            </ul>

            <h3 className="mt-3 border-t border-line pt-3 text-sm font-bold">Cara naik level & dapat EXP</h3>
            <ul className="mt-1.5 space-y-1.5 text-xs text-mute">
              <li><b className="text-ink">{EXP_PER_LEVEL} EXP = naik 1 level</b>, maksimal Level {num(MAX_LEVEL)}. EXP tetap bertambah setelahnya.</li>
              <li><b className="text-ink">Baca chapter sampai tamat: +{EXP_CHAPTER} EXP.</b> Sekali per chapter, jeda 60 detik, maks. 50 chapter per hari (WIB).</li>
              <li><b className="text-ink">Komentar komik/seri: +{EXP_COMMENT} EXP.</b> Jeda 30 detik, maks. 10 komentar per hari (WIB). Obrolan global tidak memberi EXP.</li>
              <li><b className="text-ink">Ulasan/rating web: +{num(EXP_WEB_REVIEW)} EXP.</b> Sekali seumur hidup per akun.</li>
              <li><b className="text-ink">Developer:</b> khusus tim pengembang RisuuMik, menggantikan tampilan gelar level.</li>
            </ul>
          </div>
        </div>
      </div>
    </>
  );
}

type RowProps = { level?: number; developer?: boolean; mark: string | null; detail: string; sub: string };

function Row({ level, developer, mark, detail, sub }: RowProps) {
  return (
    <li className={`flex items-center justify-between gap-2 rounded-xl border px-2.5 py-2 ${mark ? "border-cyan/50 bg-blue/10" : "border-line bg-card"}`}>
      <span className="flex min-w-0 flex-col items-start gap-1">
        <TitleBadge level={level} developer={developer} />
        {mark && <span className="text-[10px] font-bold text-cyan">{mark}</span>}
      </span>
      <span className="shrink-0 text-right text-xs">
        <span className="block font-bold">{detail}</span>
        <span className="block text-mute">{sub}</span>
      </span>
    </li>
  );
}

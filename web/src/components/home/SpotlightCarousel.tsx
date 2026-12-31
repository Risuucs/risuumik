"use client";

import Link from "next/link";
import { useCallback, useEffect, useRef, useState, type CSSProperties, type PointerEvent } from "react";
import { FadeImage } from "@/components/FadeImage";
import type { RankedComic } from "@/lib/sources/types";

const AUTO_SLIDE_MS = 5000;
const SWIPE_THRESHOLD = 42;

const TYPE_LABELS: Record<string, string> = {
  manga: "Manga",
  manhwa: "Manhwa",
  manhua: "Manhua",
};

function circularOffset(index: number, active: number, total: number): number {
  let diff = index - active;
  if (diff > total / 2) diff -= total;
  if (diff < -total / 2) diff += total;
  return diff;
}

export function SpotlightCarousel({ items }: { items: RankedComic[] }) {
  const total = items.length;
  const [active, setActive] = useState(() => (total >= 3 ? 1 : 0));
  const [paused, setPaused] = useState(false);
  const [reduceMotion, setReduceMotion] = useState(false);
  const pointerStartX = useRef<number | null>(null);
  const didSwipe = useRef(false);

  useEffect(() => {
    const mq = window.matchMedia("(prefers-reduced-motion: reduce)");
    const apply = () => setReduceMotion(mq.matches);
    apply();
    mq.addEventListener("change", apply);
    return () => mq.removeEventListener("change", apply);
  }, []);

  const step = useCallback(
    (delta: number) => {
      if (total <= 1) return;
      setActive((prev) => (prev + delta + total) % total);
    },
    [total],
  );

  useEffect(() => {
    if (total <= 1 || paused || reduceMotion) return;
    const id = window.setInterval(() => {
      setActive((prev) => (prev + 1) % total);
    }, AUTO_SLIDE_MS);
    return () => window.clearInterval(id);
  }, [total, paused, reduceMotion]);

  if (!total) return null;

  const safeActive = active % total;

  const onPointerDown = (e: PointerEvent<HTMLDivElement>) => {
    pointerStartX.current = e.clientX;
    didSwipe.current = false;
    setPaused(true);
  };

  const onPointerUp = (e: PointerEvent<HTMLDivElement>) => {
    if (pointerStartX.current !== null) {
      const dx = e.clientX - pointerStartX.current;
      if (Math.abs(dx) >= SWIPE_THRESHOLD) {
        didSwipe.current = true;
        step(dx < 0 ? 1 : -1);
      }
    }
    pointerStartX.current = null;
    setPaused(false);
  };

  const onPointerCancel = () => {
    pointerStartX.current = null;
    setPaused(false);
  };

  return (
    <section
      aria-label="Sorotan komik"
      className="mb-8"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
      onFocus={() => setPaused(true)}
      onBlur={() => setPaused(false)}
    >
      <div className="mb-3 flex items-center justify-between gap-2">
        <h2 className="font-head text-xl font-extrabold text-ink">Sorotan</h2>
        {total > 1 && (
          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={() => step(-1)}
              aria-label="Sorotan sebelumnya"
              className="press flex size-9 items-center justify-center rounded-full border border-line bg-card text-lg font-bold text-ink hover:border-cyan hover:text-cyan focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan"
            >
              ‹
            </button>
            <button
              type="button"
              onClick={() => step(1)}
              aria-label="Sorotan berikutnya"
              className="press flex size-9 items-center justify-center rounded-full border border-line bg-card text-lg font-bold text-ink hover:border-cyan hover:text-cyan focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan"
            >
              ›
            </button>
          </div>
        )}
      </div>

      <div
        className="relative h-[284px] select-none overflow-hidden sm:h-[346px]"
        style={{ perspective: "1100px", touchAction: "pan-y" }}
        onPointerDown={onPointerDown}
        onPointerUp={onPointerUp}
        onPointerCancel={onPointerCancel}
      >
        <div
          className="relative mx-auto size-full"
          style={{ ["--gap" as string]: "clamp(108px, 16vw, 178px)" } as CSSProperties}
        >
          {items.map((comic, index) => {
            const diff = circularOffset(index, safeActive, total);
            const abs = Math.abs(diff);
            if (abs > 3) return null;

            const isCenter = abs === 0;
            const scale = isCenter ? 1 : abs === 1 ? 0.84 : abs === 2 ? 0.7 : 0.58;
            const opacity = isCenter ? 1 : abs === 1 ? 0.72 : abs === 2 ? 0.42 : 0.16;
            const rotateY = diff * -6;
            const zIndex = 20 - abs;
            const ratingLabel =
              typeof comic.rating === "number" && comic.rating > 0 ? comic.rating.toFixed(1) : null;
            const typeLabel = comic.type ? TYPE_LABELS[comic.type] : null;
            const href = `/komik/${comic.sourceId}:${comic.id}`;

            const cardStyle: CSSProperties = {
              transform: `translate(-50%, -50%) translateX(calc(${diff} * var(--gap))) scale(${scale}) rotateY(${rotateY}deg)`,
              opacity,
              zIndex,
            };

            const cardInner = (
              <div
                className={`relative aspect-[3/4] w-[184px] overflow-hidden rounded-2xl border bg-card sm:w-[232px] ${
                  isCenter
                    ? "border-cyan/60 shadow-[0_14px_34px_-12px_rgba(37,99,235,0.65)]"
                    : "border-line"
                }`}
              >
                <FadeImage src={comic.cover} alt={comic.title} priority={abs <= 1} className="size-full" />
                <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-bg via-bg/20 to-transparent" />

                <div className="pointer-events-none absolute left-2 right-2 top-2 flex items-center justify-between gap-1.5">
                  {ratingLabel ? (
                    <span className="inline-flex items-center gap-1 rounded-full border border-line bg-bg/85 px-2 py-0.5 text-[11px] font-bold text-star backdrop-blur-sm">
                      ★ {ratingLabel}
                    </span>
                  ) : (
                    <span />
                  )}
                  {typeLabel && (
                    <span className="rounded-full bg-blue/90 px-2 py-0.5 text-[10px] font-bold text-white">
                      {typeLabel}
                    </span>
                  )}
                </div>

                <div className="pointer-events-none absolute inset-x-0 bottom-0 p-3">
                  <p className="line-clamp-2 text-sm font-extrabold leading-snug text-ink drop-shadow">
                    {comic.title}
                  </p>
                </div>
              </div>
            );

            return (
              <div
                key={`${comic.sourceId}:${comic.id}`}
                style={cardStyle}
                className={`absolute left-1/2 top-1/2 ${
                  reduceMotion ? "" : "transition-[transform,opacity] duration-500 ease-[cubic-bezier(.22,1,.36,1)]"
                }`}
              >
                {isCenter ? (
                  <Link
                    href={href}
                    draggable={false}
                    onClick={(e) => {
                      if (didSwipe.current) {
                        e.preventDefault();
                        didSwipe.current = false;
                      }
                    }}
                    className="block rounded-2xl focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan"
                  >
                    {cardInner}
                  </Link>
                ) : (
                  <button
                    type="button"
                    onClick={() => {
                      if (didSwipe.current) {
                        didSwipe.current = false;
                        return;
                      }
                      setActive(index);
                    }}
                    aria-label={`Pilih ${comic.title}`}
                    className="block cursor-pointer rounded-2xl focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan"
                  >
                    {cardInner}
                  </button>
                )}
              </div>
            );
          })}
        </div>
      </div>

      {total > 1 && (
        <div className="mt-2 flex items-center justify-center gap-1.5" role="tablist" aria-label="Slide sorotan">
          {items.map((comic, index) => {
            const isCurrent = index === safeActive;
            return (
              <button
                key={`${comic.sourceId}:${comic.id}`}
                type="button"
                role="tab"
                aria-selected={isCurrent}
                aria-label={`Slide ${index + 1}: ${comic.title}`}
                onClick={() => setActive(index)}
                className={`h-1.5 rounded-full transition-all duration-300 motion-reduce:transition-none ${
                  isCurrent ? "w-5 bg-cyan" : "w-1.5 bg-dim/50 hover:bg-mute"
                }`}
              />
            );
          })}
        </div>
      )}
    </section>
  );
}

"use client";
import { useEffect, useRef } from "react";

export interface ReadingProgress {
  sourceId: string;
  comicId: string;
  chapterId: string;
  /** Mulai dari 1. */
  page: number;
  total: number;
}

/** Panggil `onChange` setelah posisi diam `delay` ms, dan sekali lagi saat halaman ditinggalkan. */
export function useProgress(progress: ReadingProgress, onChange?: (p: ReadingProgress) => void, delay = 1000) {
  const latest = useRef({ progress, onChange });
  const active = !!onChange;
  const pending = useRef(false);

  useEffect(() => {
    latest.current = { progress, onChange };
  });

  const flush = useRef(() => {
    if (!pending.current) return;
    pending.current = false;
    latest.current.onChange?.(latest.current.progress);
  });

  useEffect(() => {
    pending.current = true;
    const timer = setTimeout(flush.current, delay);
    return () => clearTimeout(timer);
  }, [progress.chapterId, progress.page, delay, active]);

  useEffect(() => {
    const leave = flush.current;
    window.addEventListener("pagehide", leave);
    return () => {
      window.removeEventListener("pagehide", leave);
      leave();
    };
  }, []);
}

"use client";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";
import { nextScroll, SCROLL_START } from "@/lib/scroll";

/** Keadaan gulir, dibaca paling banyak sekali per frame. */
export function useScrollState() {
  const [state, setState] = useState(SCROLL_START);
  const path = usePathname();

  useEffect(() => {
    let frame = 0;
    // Anchor berubah tiap frame; disimpan di sini agar tidak memicu render.
    let last: typeof SCROLL_START | null = null;
    const read = () => {
      frame = 0;
      const max = document.documentElement.scrollHeight - window.innerHeight;
      const y = window.scrollY;
      // Bacaan pertama di halaman ini belum punya arah, jadi navigasi tetap tampil.
      last = last ? nextScroll(last, y, max) : { ...nextScroll(SCROLL_START, y, max), anchor: y, direction: "up" };
      const next = last;
      setState((prev) =>
        next.direction === prev.direction && next.scrolled === prev.scrolled && next.atBottom === prev.atBottom
          && (next.y > 60) === (prev.y > 60) && (next.y > 120) === (prev.y > 120) ? prev : next);
    };
    const queue = () => { frame ||= requestAnimationFrame(read); };
    queue();
    window.addEventListener("scroll", queue, { passive: true });
    window.addEventListener("resize", queue, { passive: true });
    return () => {
      cancelAnimationFrame(frame);
      window.removeEventListener("scroll", queue);
      window.removeEventListener("resize", queue);
    };
  }, [path]);

  return state;
}

const TYPING = "input:not([type=range],[type=checkbox],[type=radio],[type=button],[type=submit]),textarea,select,[contenteditable=true]";

/** Benar saat dialog terbuka atau pengguna sedang mengisi kolom. */
export function useBusy() {
  const [busy, setBusy] = useState(false);
  useEffect(() => {
    const check = () => setBusy(!!document.querySelector("dialog[open]") || !!document.activeElement?.matches(TYPING));
    // focusout terjadi sebelum fokus pindah, jadi diperiksa sesudahnya.
    const later = () => setTimeout(check);
    const watcher = new MutationObserver(check);
    watcher.observe(document.body, { subtree: true, childList: true, attributes: true, attributeFilter: ["open"] });
    document.addEventListener("focusin", check);
    document.addEventListener("focusout", later);
    check();
    return () => {
      watcher.disconnect();
      document.removeEventListener("focusin", check);
      document.removeEventListener("focusout", later);
    };
  }, []);
  return busy;
}

"use client";
import { useEffect, useRef } from "react";

/**
 * Fade-in-up sekali saat masuk layar. HTML dari server selalu terlihat: hanya
 * elemen yang masih di bawah layar yang disembunyikan, jadi tanpa JavaScript
 * atau IntersectionObserver tidak ada yang hilang.
 */
export function ScrollReveal({ as: Tag = "div", index = 0, className, children }: {
  as?: "div" | "li"; index?: number; className?: string; children: React.ReactNode;
}) {
  const ref = useRef<HTMLElement>(null);

  useEffect(() => {
    const node = ref.current!;
    if (!("IntersectionObserver" in window) || node.getBoundingClientRect().top < window.innerHeight) return;
    node.dataset.reveal = "wait";
    // Margin atas sangat besar: elemen yang sudah terlewat (lompat gulir, navigasi balik) ikut dianggap masuk.
    const observer = new IntersectionObserver(([entry]) => {
      if (!entry.isIntersecting) return;
      node.dataset.reveal = "in";
      observer.disconnect();
    }, { rootMargin: "100000px 0px -30px 0px", threshold: 0 });
    observer.observe(node);
    return () => {
      observer.disconnect();
      delete node.dataset.reveal;
    };
  }, []);

  return (
    <Tag ref={ref as React.Ref<HTMLDivElement & HTMLLIElement>} className={className}
      style={{ "--delay": `${Math.min(index, 5) * 50}ms` } as React.CSSProperties}>
      {children}
    </Tag>
  );
}

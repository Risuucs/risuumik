"use client";
import Link from "next/link";
import { useEffect, useState } from "react";

/** Tab berbentuk segmen; penandanya meluncur begitu ditekan, tidak menunggu halaman. */
export function SegmentTabs({ label, tabs, active, onSelect }: {
  label: string;
  active: string;
  tabs: { id: string; label: string; href: string }[];
  /** Bila diisi, tab diganti di peramban tanpa navigasi ke server. */
  onSelect?: (id: string) => void;
}) {
  const [chosen, setChosen] = useState(active);
  useEffect(() => setChosen(active), [active]);
  const index = Math.max(0, tabs.findIndex((t) => t.id === chosen));

  return (
    <nav aria-label={label} className="mb-4 rounded-xl bg-card p-1">
      <div className="relative flex">
        <span aria-hidden className="slider absolute inset-y-0 left-0 rounded-lg bg-blue" style={{ width: `${100 / tabs.length}%`, transform: `translateX(${index * 100}%)` }} />
        {tabs.map((t) => (
          <Link key={t.id} href={t.href} replace onClick={(e) => {
              // Ctrl/klik tengah tetap membuka tab peramban baru.
              if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
              setChosen(t.id);
              if (onSelect) {
                e.preventDefault();
                onSelect(t.id);
              }
            }} aria-current={active === t.id ? "page" : undefined}
            className={`press relative flex-1 rounded-lg py-2 text-center text-sm font-bold ${chosen === t.id ? "" : "text-mute"}`}>
            {t.label}
          </Link>
        ))}
      </div>
    </nav>
  );
}

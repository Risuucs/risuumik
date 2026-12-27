"use client";
import { useState } from "react";

export function Synopsis({ text }: { text: string }) {
  const [open, setOpen] = useState(false);
  if (!text) return <p className="text-sm text-mute">Belum ada sinopsis.</p>;
  const long = text.length > 180;
  return (
    <div>
      <p className={`whitespace-pre-line text-sm text-mute ${open || !long ? "" : "line-clamp-4"}`}>{text}</p>
      {long && (
        <button type="button" aria-expanded={open} onClick={() => setOpen(!open)} className="mt-1 text-sm font-bold text-cyan">
          {open ? "Tutup" : "Baca selengkapnya"}
        </button>
      )}
    </div>
  );
}

const tabs = ["Detail Komik", "Komentar", "Review"] as const;

export function InfoTabs({ children, comments, review }: { children: React.ReactNode; comments: React.ReactNode; review: React.ReactNode }) {
  const [tab, setTab] = useState<(typeof tabs)[number] | null>(null);
  return (
    <div>
      <div className="grid grid-cols-3 gap-2">
        {tabs.map((t) => (
          <button key={t} type="button" aria-expanded={tab === t} onClick={() => setTab(tab === t ? null : t)}
            className={`rounded-lg border px-2 py-2.5 text-xs font-bold ${tab === t ? "border-blue bg-blue" : "border-line bg-card"}`}>
            {t}
          </button>
        ))}
      </div>
      {tab && (
        <div className="panel mt-2 text-sm">
          {tab === "Detail Komik" ? children : tab === "Komentar" ? comments : review}
        </div>
      )}
    </div>
  );
}

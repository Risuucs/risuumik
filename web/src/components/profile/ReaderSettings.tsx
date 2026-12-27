"use client";
import { useEffect, useState } from "react";
import { load, save } from "@/lib/storage";

interface Prefs { mode: "scroll" | "paged"; saver: boolean; wide?: boolean }
const defaults: Prefs = { mode: "scroll", saver: false };

export function ReaderSettings({ sources }: { sources: string[] }) {
  const [prefs, setPrefs] = useState<Prefs>(defaults);
  useEffect(() => setPrefs({ ...defaults, ...load<Partial<Prefs>>("reader", {}) }), []);
  const set = (change: Partial<Prefs>) => {
    const next = { ...prefs, ...change };
    setPrefs(next);
    save("reader", next);
  };
  return (
    <section className="panel space-y-3 text-sm">
      <h2 className="font-head text-lg font-extrabold">Pengaturan Reader</h2>
      <label className="flex items-center justify-between gap-3">
        Mode baca
        <select value={prefs.mode} onChange={(e) => set({ mode: e.target.value as Prefs["mode"] })} className="rounded-lg border border-line bg-lift p-2">
          <option value="scroll">Gulir vertikal</option>
          <option value="paged">Per halaman</option>
        </select>
      </label>
      <label className="flex items-center justify-between gap-3">
        Hemat data
        <input type="checkbox" checked={prefs.saver} onChange={(e) => set({ saver: e.target.checked })} className="size-5 accent-blue" />
      </label>
      <p className="text-mute">Sumber aktif: {sources.join(", ")}.</p>
    </section>
  );
}

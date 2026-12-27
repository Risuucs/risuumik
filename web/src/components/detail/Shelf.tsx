"use client";
import { useEffect, useState } from "react";
import { Bookmark } from "lucide-react";
import { load, save } from "@/lib/storage";

const statuses = { "": "Status Baca", plan: "Akan dibaca", reading: "Sedang dibaca", done: "Selesai dibaca" };
interface Entry { bookmark: boolean; status: keyof typeof statuses }
const empty: Entry = { bookmark: false, status: "" };

/** Simpanan tamu di perangkat ini. Tahap 4: sinkronkan ke Supabase. */
export function Shelf({ comicKey }: { comicKey: string }) {
  const key = `shelf:${comicKey}`;
  const [entry, setEntry] = useState<Entry>(empty);
  useEffect(() => setEntry(load(key, empty)), [key]);

  const update = (next: Entry) => {
    setEntry(next);
    save(key, next);
  };
  const box = "w-full rounded-lg border bg-card px-3 py-3 text-sm font-bold";
  return (
    <div>
      <div className="grid grid-cols-2 gap-2">
        <button type="button" aria-pressed={entry.bookmark} onClick={() => update({ ...entry, bookmark: !entry.bookmark })}
          className={`${box} flex items-center justify-center gap-2 ${entry.bookmark ? "border-cyan text-cyan" : "border-line"}`}>
          <Bookmark size={16} className={entry.bookmark ? "fill-cyan" : ""} />
          {entry.bookmark ? "Tersimpan" : "Bookmark"}
        </button>
        <select aria-label="Status Baca" value={entry.status} onChange={(e) => update({ ...entry, status: e.target.value as Entry["status"] })}
          className={`${box} text-center ${entry.status ? "border-cyan text-cyan" : "border-line"}`}>
          {Object.entries(statuses).map(([v, label]) => <option key={v} value={v}>{label}</option>)}
        </select>
      </div>
      <p className="mt-1 text-center text-[11px] text-dim">Tersimpan di perangkat ini saja.</p>
    </div>
  );
}

import { Star } from "lucide-react";

/** Pilihan 1–5 bintang dengan label skor. */
export function StarInput({ value, onChange }: { value: number; onChange: (n: number) => void }) {
  return (
    <div className="-ml-2 flex items-center">
      {[1, 2, 3, 4, 5].map((n) => (
        <button key={n} type="button" onClick={() => onChange(n)} aria-label={`${n} bintang`} aria-pressed={value === n}
          className="grid size-10 place-items-center rounded-full">
          <Star className={n <= value ? "fill-star text-star" : "text-mute"} />
        </button>
      ))}
      {value > 0 && <span className="ml-2 text-sm font-bold tabular-nums text-mute">{value}/5</span>}
    </div>
  );
}

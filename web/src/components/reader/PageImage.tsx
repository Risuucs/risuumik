"use client";
import { useEffect, useRef, useState } from "react";
import { RotateCw } from "lucide-react";

/** Satu halaman komik: indikator muat dan tombol muat ulang. Beri `key={src}` agar state ikut berganti. */
export function PageImage({ src, number, eager, fit }: { src: string; number: number; eager: boolean; fit: string }) {
  const [state, setState] = useState<"loading" | "done" | "error">("loading");
  const [attempt, setAttempt] = useState(0);
  const img = useRef<HTMLImageElement>(null);

  // Gambar bisa selesai sebelum React aktif, sehingga onLoad/onError terlewat.
  useEffect(() => {
    const el = img.current;
    if (el?.complete) setState(el.naturalWidth ? "done" : "error");
  }, [attempt]);

  if (state === "error") {
    return (
      <div className="grid min-h-[50vh] w-full place-content-center gap-3 p-4 text-center">
        <p className="text-sm text-mute">Halaman {number} gagal dimuat.</p>
        <button type="button" className="btn" onClick={(e) => { e.stopPropagation(); setState("loading"); setAttempt(attempt + 1); }}>
          <RotateCw size={16} />Muat ulang
        </button>
      </div>
    );
  }
  return (
    <div className={`relative w-full ${state === "done" ? "" : "min-h-[60vh]"}`}>
      {state === "loading" && (
        <p role="status" className="shimmer !absolute inset-0 grid place-items-center text-sm text-mute">
          <span className="animate-pulse">Memuat halaman {number}...</span>
        </p>
      )}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img ref={img} key={attempt} src={attempt ? `${src}&retry=${attempt}` : src} alt={`Halaman ${number}`}
        loading={eager ? "eager" : "lazy"} fetchPriority={eager ? "high" : "auto"} decoding="async" draggable={false}
        onLoad={() => setState("done")} onError={() => setState("error")}
        className={`mx-auto block motion-safe:transition-opacity ${state === "done" ? "opacity-100" : "opacity-0"} ${fit}`} />
    </div>
  );
}

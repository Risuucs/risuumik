"use client";
import { useEffect, useLayoutEffect, useRef, useState } from "react";

/** Gambar yang sudah pernah tampil; dipasang lagi tanpa shimmer dan tanpa fade. */
const seen = new Set<string>();
// useLayoutEffect berjalan sebelum layar digambar; di server tidak tersedia.
const useBeforePaint = typeof window === "undefined" ? useEffect : useLayoutEffect;

/**
 * Gambar dengan shimmer lalu muncul perlahan. Ukuran ditentukan `className` pembungkus,
 * jadi tata letak tidak loncat. `priority` hanya untuk gambar di atas lipatan layar.
 */
export function FadeImage({ src, alt = "", priority, className }: { src: string | null; alt?: string; priority?: boolean; className: string }) {
  const [done, setDone] = useState<string | null>(() => (src && seen.has(src) ? src : null));
  const img = useRef<HTMLImageElement>(null);

  // Gambar bisa selesai sebelum React aktif, sehingga onLoad terlewat.
  useBeforePaint(() => {
    if (img.current?.complete) setDone(src);
  }, [src]);

  return (
    <div className={`overflow-hidden bg-lift ${src && done !== src ? "shimmer" : "relative"} ${className}`}>
      {src && (
        // Sudah lewat /api/img; tidak perlu pengolahan gambar tambahan.
        // eslint-disable-next-line @next/next/no-img-element
        <img ref={img} src={src} alt={alt} loading={priority ? "eager" : "lazy"} fetchPriority={priority ? "high" : "auto"} decoding="async"
          onLoad={() => {
            seen.add(src);
            setDone(src);
          }} onError={() => setDone(src)}
          className={`cover-img size-full object-cover ${done === src ? "opacity-100" : "opacity-0"}`} />
      )}
    </div>
  );
}

"use client";
import { useEffect, useRef, useState } from "react";

interface Props {
  name: string;
  /** `profiles.avatar_url`: URL publik bucket `avatars`. */
  url: string | null | undefined;
  /** Sisi dalam px. */
  size?: number;
}

/** Foto profil bulat; inisial nama bila tidak ada atau gagal dimuat. */
export function UserAvatar({ name, url, size = 36 }: Props) {
  const [failed, setFailed] = useState<string | null>(null);
  const img = useRef<HTMLImageElement>(null);

  // Gambar bisa gagal sebelum React aktif, sehingga onError terlewat.
  useEffect(() => {
    if (url && img.current?.complete && !img.current.naturalWidth) setFailed(url);
  }, [url]);

  const box = { width: size, height: size };
  if (url && failed !== url) {
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img ref={img} src={url} alt="" style={box} referrerPolicy="no-referrer" onError={() => setFailed(url)}
        className="shrink-0 rounded-full bg-lift object-cover" />
    );
  }
  return (
    <span aria-hidden style={{ ...box, fontSize: size * 0.42 }}
      className="grid shrink-0 place-items-center rounded-full border border-cyan/40 bg-blue font-bold text-white">
      {(Array.from(name.trim())[0] ?? "?").toUpperCase()}
    </span>
  );
}

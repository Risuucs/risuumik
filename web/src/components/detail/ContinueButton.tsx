"use client";
import Link from "next/link";
import { useEffect, useState } from "react";
import { chapterName, type HistoryRow } from "@/lib/library";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

/** Tombol "Lanjut baca" bila ada riwayat; bila tidak, tombol bawaan (`children`). */
export function ContinueButton({ sourceId, comicId, children }: { sourceId: string; comicId: string; children: React.ReactNode }) {
  const user = useUser();
  const [last, setLast] = useState<Pick<HistoryRow, "chapter_slug" | "chapter_number" | "chapter_title"> | null>(null);

  useEffect(() => {
    setLast(null);
    if (!user) return;
    let stale = false;
    supabase()?.from("reading_history").select("chapter_slug, chapter_number, chapter_title")
      .match({ user_id: user.id, source_id: sourceId, comic_slug: comicId })
      .order("read_at", { ascending: false }).limit(1).maybeSingle()
      .then(({ data }) => !stale && setLast(data));
    return () => {
      stale = true;
    };
  }, [user, sourceId, comicId]);

  if (!last) return children;
  return (
    <Link href={`/baca/${sourceId}:${last.chapter_slug}`} prefetch={false} className="btn w-full">
      Lanjut baca {chapterName(last)}
    </Link>
  );
}

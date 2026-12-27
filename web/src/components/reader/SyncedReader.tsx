"use client";
import { useCallback, useEffect, useRef, useState, type ComponentProps } from "react";
import { Reader } from "./Reader";
import { EXP_CHAPTER } from "@/lib/level";
import { resumePage, type ComicRef } from "@/lib/library";
import type { ReadingProgress } from "@/lib/progress";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

type Props = Omit<ComponentProps<typeof Reader>, "onProgressChange" | "onFinish" | "initialPage"> & {
  cover: string | null;
  chapterNumber: number | null;
  chapterTitle: string;
};

/** Menyambungkan Reader ke riwayat, EXP, dan menit baca di Supabase. */
export function SyncedReader({ cover, chapterNumber, chapterTitle, ...reader }: Props) {
  const user = useUser();
  const { sourceId, comicId, chapterId, comicTitle } = reader;
  // Riwayat baru ditulis setelah posisi lama terbaca, agar tidak tertimpa halaman 1.
  const [resume, setResume] = useState<{ userId: string; page: number } | null>(null);
  const [gained, setGained] = useState(false);
  const awarded = useRef(false);
  const ready = !!user && resume?.userId === user.id;

  useEffect(() => {
    if (!user) return;
    let stale = false;
    supabase()?.from("reading_history").select("last_page, total_pages")
      .match({ user_id: user.id, source_id: sourceId, comic_slug: comicId, chapter_slug: chapterId })
      .maybeSingle()
      .then(({ data, error }) => {
        // Gagal membaca: jangan menulis, supaya posisi tersimpan tidak rusak.
        if (stale || error) return;
        setResume({ userId: user.id, page: data ? resumePage(data.last_page, data.total_pages) : 1 });
      });
    return () => {
      stale = true;
    };
  }, [user, sourceId, comicId, chapterId]);

  // Menit baca untuk statistik Profil; server menolak yang terlalu rapat.
  useEffect(() => {
    if (!user) return;
    const timer = setInterval(() => {
      if (document.visibilityState === "visible") supabase()?.rpc("add_reading_minute").then();
    }, 60_000);
    return () => clearInterval(timer);
  }, [user]);

  async function record(p: ReadingProgress) {
    const row: ComicRef = { source_id: sourceId, comic_slug: comicId, comic_title: comicTitle, cover_url: cover };
    await supabase()?.from("reading_history").upsert(
      {
        ...row,
        user_id: user!.id,
        chapter_slug: chapterId,
        chapter_number: chapterNumber,
        chapter_title: chapterTitle,
        last_page: p.page - 1,
        total_pages: p.total,
        read_at: new Date().toISOString(),
      },
      { onConflict: "user_id,source_id,comic_slug,chapter_slug" },
    );
  }

  const finish = useCallback(async () => {
    if (!user || awarded.current) return;
    awarded.current = true;
    // Jeda, duplikat, dan batas harian dijaga server.
    const res = await supabase()?.rpc("award_chapter_exp", { p_source_id: sourceId, p_comic_slug: comicId, p_chapter_slug: chapterId });
    if (res?.error) awarded.current = false;
    else if ((res?.data as { awarded?: boolean } | null)?.awarded) setGained(true);
  }, [user, sourceId, comicId, chapterId]);

  useEffect(() => {
    if (!gained) return;
    const timer = setTimeout(() => setGained(false), 3000);
    return () => clearTimeout(timer);
  }, [gained]);

  return (
    <>
      <Reader {...reader} initialPage={ready ? resume.page : undefined} onProgressChange={ready ? record : undefined} onFinish={finish} />
      {gained && <p role="status" className="pop fixed inset-x-0 top-20 z-30 mx-auto w-fit rounded-full bg-blue px-4 py-2 text-sm font-bold">+{EXP_CHAPTER} EXP</p>}
    </>
  );
}

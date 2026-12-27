"use client";
import { useCallback, useEffect, useState } from "react";
import { latestPerComic, type Category, type ComicRef, type HistoryRow } from "./library";
import { supabase } from "./supabase/client";

export type Favorite = ComicRef & { category: Category };
export type Part = "favorites" | "history";
interface Data { favorites?: Favorite[]; history?: HistoryRow[] }

// Hanya di memori tab peramban: hilang saat dimuat ulang, dan dibuang bila akunnya berganti.
let cache: { userId: string; data: Data } | null = null;
const running = new Map<string, Promise<boolean>>();

function own(userId: string) {
  if (cache?.userId !== userId) cache = { userId, data: {} };
  return cache;
}

async function request(userId: string, part: Part) {
  const sb = supabase();
  if (!sb) return false;
  const target = own(userId);
  if (part === "favorites") {
    const { data, error } = await sb.from("user_favorites")
      .select("source_id, comic_slug, comic_title, cover_url, category")
      .eq("user_id", userId).order("updated_at", { ascending: false });
    if (error) return false;
    target.data.favorites = data as Favorite[];
  } else {
    const { data, error } = await sb.from("reading_history")
      .select("source_id, comic_slug, comic_title, cover_url, chapter_slug, chapter_number, chapter_title, last_page, total_pages, read_at")
      .eq("user_id", userId).order("read_at", { ascending: false }).limit(200);
    if (error) return false;
    target.data.history = latestPerComic(data as HistoryRow[]);
  }
  return true;
}

/** Permintaan yang sama dan masih berjalan dipakai bersama. */
function fetchPart(userId: string, part: Part) {
  const key = `${userId}:${part}`;
  let job = running.get(key);
  if (!job) {
    job = request(userId, part).catch(() => false).finally(() => running.delete(key));
    running.set(key, job);
  }
  return job;
}

/**
 * Isi Pustaka milik `userId`. Kedua bagian diambil bersamaan; yang sudah ada di cache langsung tampil
 * lalu diperbarui diam-diam setiap `refreshKey` (tab) berganti.
 */
export function useLibrary(userId: string | null | undefined, refreshKey: string) {
  const [, setVersion] = useState(0);
  const [failed, setFailed] = useState<Partial<Record<Part, boolean>>>({});

  const reload = useCallback(() => {
    if (!userId) return;
    for (const part of ["favorites", "history"] as const) {
      fetchPart(userId, part).then((ok) => {
        setFailed((f) => ({ ...f, [part]: !ok }));
        setVersion((v) => v + 1);
      });
    }
  }, [userId]);

  useEffect(() => {
    if (userId === null) cache = null;
    setFailed({});
  }, [userId]);
  useEffect(reload, [reload, refreshKey]);

  // Data akun lain tidak pernah dikembalikan, bahkan sebelum efek berjalan.
  const data: Data = userId && cache?.userId === userId ? cache.data : {};
  return { data, failed, reload };
}

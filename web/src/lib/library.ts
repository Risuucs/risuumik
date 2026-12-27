// Bentuk data harus sama dengan aplikasi Android (satu database).
import { allowedImage, proxied } from "./sources/images";

export const categories = { reading: "Sedang dibaca", plan: "Akan dibaca", completed: "Selesai dibaca" } as const;
export type Category = keyof typeof categories;

export interface ComicRef {
  source_id: string;
  comic_slug: string;
  comic_title: string;
  cover_url: string | null;
}

export interface HistoryRow extends ComicRef {
  chapter_slug: string;
  chapter_number: number | null;
  chapter_title: string | null;
  /** Mulai dari 0, seperti di aplikasi. */
  last_page: number;
  total_pages: number;
  read_at: string;
}

/** Alamat asli dari `/api/img?url=...`; aplikasi Android tidak bisa memakai alamat proxy web. */
export function sourceCover(cover: string | null): string | null {
  if (!cover?.startsWith("/api/img?")) return cover;
  return new URLSearchParams(cover.slice("/api/img?".length)).get("url");
}

/** Sampul dari database yang boleh ditampilkan di web (lewat proxy), atau null. */
export const displayCover = (stored: string | null) => (stored && allowedImage(stored) ? proxied(stored) : null);

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
/** Sumber lain (hasil impor di aplikasi) tidak bisa dibuka di web. */
export const onWeb = (sourceId: string, slug: string) => sourceId === "mangadex" && UUID.test(slug);

/** `rows` berurutan terbaru dulu; sisakan satu per komik. */
export function latestPerComic<T extends ComicRef>(rows: T[]): T[] {
  const seen = new Set<string>();
  return rows.filter((r) => {
    const key = `${r.source_id}:${r.comic_slug}`;
    return !seen.has(key) && !!seen.add(key);
  });
}

export const chapterName = (row: Pick<HistoryRow, "chapter_number" | "chapter_title">) =>
  row.chapter_number === null ? (row.chapter_title ?? "Chapter") : `Ch. ${Number(row.chapter_number)}`;

/** Halaman (mulai 1) untuk melanjutkan; yang sudah tamat mulai dari awal. */
export const resumePage = (lastPage: number, total: number) => (lastPage >= total - 1 ? 1 : lastPage + 1);

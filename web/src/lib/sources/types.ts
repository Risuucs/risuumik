// Kontrak seragam untuk semua sumber. UI hanya boleh bergantung pada file ini.

export type ComicType = "manga" | "manhwa" | "manhua";
export type ComicStatus = "ongoing" | "completed" | "hiatus" | "cancelled";
export type ComicSort = "latest" | "popular" | "relevance";

export interface ComicFilter {
  query?: string;
  type?: ComicType;
  /** ID genre dari `getGenres()` sumber yang sama. */
  genres?: string[];
  status?: ComicStatus;
  sort?: ComicSort;
  /** Mulai dari 1. */
  page?: number;
}

export interface ComicSummary {
  sourceId: string;
  id: string;
  title: string;
  /** URL siap pakai di <img>. */
  cover: string | null;
  type: ComicType | null;
  status: ComicStatus | null;
}

export interface Genre {
  id: string;
  name: string;
}

export interface ComicDetail extends ComicSummary {
  description: string;
  genres: Genre[];
  authors: string[];
  artists: string[];
  /** Halaman asli di situs sumber (untuk atribusi). */
  url: string;
}

export interface ChapterItem {
  id: string;
  number: number | null;
  title: string;
  language: string;
  publishedAt: string | null;
  /** Kelompok penerjemah, wajib ditampilkan sebagai kredit. */
  group: string | null;
}

export interface ChapterPages {
  sourceId: string;
  chapterId: string;
  pages: string[];
  /** Versi hemat data, urutan sama dengan `pages`. */
  saverPages: string[];
}

export interface Paged<T> {
  items: T[];
  page: number;
  hasNext: boolean;
}

export interface ComicSourceProvider {
  readonly id: string;
  readonly name: string;
  list(filter?: ComicFilter): Promise<Paged<ComicSummary>>;
  getGenres(): Promise<Genre[]>;
  getDetail(comicId: string): Promise<ComicDetail>;
  /** Terbaru dulu. */
  getChapters(comicId: string): Promise<ChapterItem[]>;
  getPages(chapterId: string): Promise<ChapterPages>;
}

export class SourceError extends Error {
  constructor(message: string, readonly status: number = 502) {
    super(message);
    this.name = "SourceError";
  }
}

/** Sama dengan kunci di aplikasi Android: `sourceId:comicId`. */
export const comicKey = (sourceId: string, comicId: string) => `${sourceId}:${comicId}`;

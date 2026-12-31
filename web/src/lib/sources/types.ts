// Kontrak seragam untuk semua sumber. UI hanya boleh bergantung pada file ini.

export type ComicType = "manga" | "manhwa" | "manhua";
export type ComicStatus = "ongoing" | "completed" | "hiatus" | "cancelled";
export type ComicSort = "latest" | "popular" | "rating" | "title" | "relevance";
export type ComicLanguage = "id" | "en";
export type RankingTab = "recommended" | "daily" | "weekly" | "all_time";

export interface ComicFilter {
  query?: string;
  type?: ComicType;
  /** ID genre dari `getGenres()` sumber yang sama. */
  genres?: string[];
  status?: ComicStatus;
  /** Kosong = id dan en. */
  language?: ComicLanguage;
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
  description: string;
  /** Chapter yang terakhir diunggah (bahasa apa pun), bila sumber memberitahunya. */
  latestChapterId?: string;
}

export interface ComicStats {
  rating: number | null;
  follows: number | null;
}

export interface RankedComic extends ComicSummary {
  rating?: number | null;
  follows?: number | null;
}

export interface Genre {
  id: string;
  name: string;
}

export interface ComicDetail extends ComicSummary {
  year: number | null;
  /** Kode bahasa terjemahan yang tersedia di sumber. */
  languages: string[];
  genres: Genre[];
  authors: string[];
  artists: string[];
  /** Halaman asli di situs sumber (untuk atribusi); null bila tidak dipublikasikan. */
  url: string | null;
}

export interface ChapterItem {
  id: string;
  number: number | null;
  title: string;
  language: string;
  publishedAt: string | null;
  /** Kelompok penerjemah, wajib ditampilkan sebagai kredit. */
  group: string | null;
  /** Terisi bila chapter hanya bisa dibaca di situs resmi lain. */
  externalUrl: string | null;
}

export interface ChapterInfo extends ChapterItem {
  comicId: string;
  comicTitle: string;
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
  /** Situs publik untuk atribusi, bila ada. */
  readonly website?: string;
  list(filter?: ComicFilter): Promise<Paged<ComicSummary>>;
  /** Opsional: daftar unggulan untuk coverflow spotlight Beranda. */
  getSpotlight?(limit?: number): Promise<ComicSummary[]>;
  /** Opsional: daftar ranking per tab periode untuk strip ranking Beranda. */
  getRanking?(tab: RankingTab, limit?: number): Promise<ComicSummary[]>;
  getGenres(): Promise<Genre[]>;
  /** Opsional: banyak chapter dalam satu permintaan, dikunci per ID komik. */
  getChaptersByIds?(chapterIds: string[], language?: ComicLanguage): Promise<Record<string, ChapterItem>>;
  getDetail(comicId: string): Promise<ComicDetail>;
  /** Statistik banyak komik sekaligus; yang tidak ada dilewati. */
  getStats(comicIds: string[]): Promise<Record<string, ComicStats>>;
  /** Chapter yang paling baru terbit, satu per nomor chapter. */
  getLatestChapters(comicId: string, count: number, language?: ComicLanguage): Promise<ChapterItem[]>;
  /** Terbaru dulu. Tanpa `language`: Indonesia, bila kosong Inggris. */
  getChapters(comicId: string, language?: ComicLanguage): Promise<ChapterItem[]>;
  getChapter(chapterId: string): Promise<ChapterInfo>;
  getPages(chapterId: string): Promise<ChapterPages>;
  /** Sampul tanpa memanggil sumber (untuk Pustaka), atau null. */
  coverFor(comicId: string): string | null;
}

export class SourceError extends Error {
  constructor(message: string, readonly status: number = 502) {
    super(message);
    this.name = "SourceError";
  }
}

/** Sama dengan kunci di aplikasi Android: `sourceId:comicId`. */
export const comicKey = (sourceId: string, comicId: string) => `${sourceId}:${comicId}`;

export function parseComicKey(key: string): { sourceId: string; comicId: string } | null {
  const at = key.indexOf(":");
  return at > 0 && at < key.length - 1 ? { sourceId: key.slice(0, at), comicId: key.slice(at + 1) } : null;
}

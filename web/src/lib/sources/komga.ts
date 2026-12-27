// Komga (server komik milik sendiri). REST API: https://komga.org/docs/openapi/komga-api
import "server-only";
import { KOMGA_ID, komgaImage } from "./images";
import type { KomgaConfig } from "./komga-config";
import {
  SourceError,
  type ChapterInfo,
  type ChapterItem,
  type ChapterPages,
  type ComicDetail,
  type ComicFilter,
  type ComicLanguage,
  type ComicSourceProvider,
  type ComicStats,
  type ComicStatus,
  type ComicSummary,
  type Genre,
  type Paged,
} from "./types";

const PAGE_SIZE = 20;
const DIRECT = ["image/jpeg", "image/png", "image/gif", "image/webp"];
const STATUS: Record<string, ComicStatus> = { ONGOING: "ongoing", ENDED: "completed", HIATUS: "hiatus", ABANDONED: "cancelled" };

interface Author { name: string; role: string }
interface Series {
  id: string;
  name: string;
  metadata: { title?: string; summary?: string; status?: string; genres?: string[]; language?: string };
  booksMetadata?: { summary?: string; releaseDate?: string | null; authors?: Author[] };
}
interface Book {
  id: string;
  seriesId: string;
  seriesTitle: string;
  name: string;
  created?: string;
  metadata: { title?: string; numberSort?: number };
}

function summary(s: Series): ComicSummary {
  return {
    sourceId: "komga",
    id: s.id,
    title: s.metadata.title || s.name,
    cover: komgaImage(`series/${s.id}/thumbnail`),
    type: null,
    status: STATUS[s.metadata.status ?? ""] ?? null,
    description: s.metadata.summary || s.booksMetadata?.summary || "",
  };
}

function chapter(b: Book): ChapterItem {
  const number = b.metadata.numberSort;
  return {
    id: b.id,
    number: typeof number === "number" && Number.isFinite(number) ? number : null,
    title: b.metadata.title || b.name,
    language: "",
    publishedAt: b.created ?? null,
    group: null,
    externalUrl: null,
  };
}

function requireId(id: string) {
  if (!KOMGA_ID.test(id)) throw new SourceError("ID tidak sah.", 400);
}

const is = (field: string, value: string) => ({ [field]: { operator: "is", value } });
const notDeleted = { deleted: { operator: "isFalse" } };

export class KomgaProvider implements ComicSourceProvider {
  readonly id = "komga";
  readonly name = "Komga";

  constructor(private readonly config: KomgaConfig) {}

  private async request<T>(path: string, body?: unknown): Promise<T> {
    let res: Response;
    try {
      res = await fetch(this.config.base + path, {
        method: body ? "POST" : "GET",
        headers: {
          "X-API-Key": this.config.apiKey,
          Accept: "application/json",
          ...(body ? { "Content-Type": "application/json" } : {}),
        },
        body: body ? JSON.stringify(body) : undefined,
        // Jangan ikuti redirect: kunci API tidak boleh terkirim ke host lain.
        redirect: "error",
        signal: AbortSignal.timeout(8000),
        next: { revalidate: 60 },
      });
    } catch {
      throw new SourceError("Komga tidak bisa dihubungi.");
    }
    // Pesan tidak memuat alamat server atau kunci.
    if (res.status === 404) throw new SourceError("Data tidak ditemukan di Komga.", 404);
    if (!res.ok) throw new SourceError(`Komga menolak permintaan (kode ${res.status}).`, res.status === 429 ? 429 : 502);
    return (await res.json()) as T;
  }

  async list(filter: ComicFilter = {}): Promise<Paged<ComicSummary>> {
    const page = Math.max(1, Math.floor(filter.page ?? 1) || 1);
    // Komga tidak mengenal tipe manga/manhwa/manhua atau filter bahasa terjemahan.
    if (filter.type || filter.language) return { items: [], page, hasNext: false };

    const query = filter.query?.trim().slice(0, 100);
    const sort = filter.sort ?? (query ? "relevance" : "latest");
    const params = new URLSearchParams({ page: String(page - 1), size: String(PAGE_SIZE) });
    // Tidak ada data popularitas atau rating: pakai urutan terbaru.
    if (sort !== "relevance") params.set("sort", sort === "title" ? "metadata.titleSort,asc" : "lastModified,desc");
    const conditions: object[] = [notDeleted];
    if (filter.status) conditions.push(is("seriesStatus", filter.status === "completed" ? "ENDED" : filter.status.toUpperCase()));
    for (const g of filter.genres ?? []) conditions.push(is("genre", g));

    const json = await this.request<{ content: Series[]; last: boolean }>(`/api/v1/series/list?${params}`, {
      condition: { allOf: conditions },
      ...(query ? { fullTextSearch: query } : {}),
    });
    return { items: json.content.map(summary), page, hasNext: !json.last };
  }

  async getGenres(): Promise<Genre[]> {
    const json = await this.request<{ content: string[] }>("/api/v2/genres?unpaged=true");
    return json.content.map((name) => ({ id: name, name }));
  }

  async getDetail(comicId: string): Promise<ComicDetail> {
    requireId(comicId);
    const s = await this.request<Series>(`/api/v1/series/${comicId}`);
    const people = (...roles: string[]) => [
      ...new Set((s.booksMetadata?.authors ?? []).filter((a) => roles.includes(a.role)).map((a) => a.name)),
    ];
    const year = Number(s.booksMetadata?.releaseDate?.slice(0, 4));
    return {
      ...summary(s),
      year: year || null,
      languages: s.metadata.language ? [s.metadata.language] : [],
      genres: (s.metadata.genres ?? []).map((name) => ({ id: name, name })),
      authors: people("writer"),
      artists: people("penciller", "inker"),
      // Alamat server pribadi tidak dipublikasikan.
      url: null,
    };
  }

  async getStats(): Promise<Record<string, ComicStats>> {
    return {};
  }

  private async books(seriesId: string, paging: string): Promise<ChapterItem[]> {
    requireId(seriesId);
    const json = await this.request<{ content: Book[] }>(`/api/v1/books/list?${paging}&sort=metadata.numberSort,desc`, {
      condition: { allOf: [is("seriesId", seriesId), notDeleted] },
    });
    return json.content.map(chapter);
  }

  getLatestChapters(comicId: string, count: number, _language?: ComicLanguage): Promise<ChapterItem[]> {
    return this.books(comicId, `page=0&size=${count}`);
  }

  getChapters(comicId: string): Promise<ChapterItem[]> {
    return this.books(comicId, "unpaged=true");
  }

  async getChapter(chapterId: string): Promise<ChapterInfo> {
    requireId(chapterId);
    const b = await this.request<Book>(`/api/v1/books/${chapterId}`);
    return { ...chapter(b), comicId: b.seriesId, comicTitle: b.seriesTitle };
  }

  async getPages(chapterId: string): Promise<ChapterPages> {
    requireId(chapterId);
    const list = await this.request<{ number: number; mediaType: string }[]>(`/api/v1/books/${chapterId}/pages`);
    if (!list.length) throw new SourceError("Chapter ini tidak memiliki halaman.", 404);
    const pages = list.map((p) =>
      komgaImage(`books/${chapterId}/pages/${p.number}${DIRECT.includes(p.mediaType) ? "" : "/jpeg"}`),
    );
    return { sourceId: this.id, chapterId, pages, saverPages: pages };
  }

  coverFor(comicId: string) {
    return KOMGA_ID.test(comicId) ? komgaImage(`series/${comicId}/thumbnail`) : null;
  }
}

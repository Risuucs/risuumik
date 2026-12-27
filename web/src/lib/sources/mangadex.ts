// Hanya server: MangaDex tidak mengizinkan CORS dari situs lain.
import "server-only";
import { proxied } from "./images";
import {
  SourceError,
  type ChapterInfo,
  type ChapterItem,
  type ChapterPages,
  type ComicLanguage,
  type ComicStats,
  type ComicDetail,
  type ComicFilter,
  type ComicSourceProvider,
  type ComicStatus,
  type ComicSummary,
  type ComicType,
  type Genre,
  type Paged,
} from "./types";

const API = "https://api.mangadex.org";
export const USER_AGENT = "RisuuMik-Web/0.1 (+https://github.com/Risuucs/risuumik)";
const LANGS: ComicLanguage[] = ["id", "en"];
const RATINGS = ["safe", "suggestive"];
const PAGE_SIZE = 20;
const MAX_QUEUE_MS = 8000;
const MAX_WINDOW = 10000;
const FEED_SIZE = 500;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const ORIGINAL: Record<ComicType, string[]> = { manga: ["ja"], manhwa: ["ko"], manhua: ["zh", "zh-hk"] };

type Text = Record<string, string>;
interface Rel {
  type: string;
  id?: string;
  attributes?: { fileName?: string; name?: string; title?: Text; altTitles?: Text[]; contentRating?: string };
}
interface Manga {
  id: string;
  attributes: {
    title: Text;
    altTitles?: Text[];
    description?: Text;
    status?: string;
    originalLanguage?: string;
    tags?: Tag[];
    year?: number | null;
    contentRating?: string;
    availableTranslatedLanguages?: (string | null)[];
  };
  relationships: Rel[];
}
interface Tag {
  id: string;
  attributes: { name: Text; group?: string };
}
interface Chapter {
  id: string;
  attributes: { chapter: string | null; title: string | null; translatedLanguage: string; publishAt?: string; externalUrl?: string | null; pages?: number };
  relationships: Rel[];
}

// Jeda antarpermintaan per instance server (batas MangaDex sekitar 5 per detik per IP).
let nextSlot = 0;
async function throttle() {
  const now = Date.now();
  const wait = Math.max(0, nextSlot - now);
  // Antrean terlalu panjang: lebih baik gagal daripada halaman menggantung.
  if (wait > MAX_QUEUE_MS) throw new SourceError("Server sedang sibuk. Coba lagi sebentar.", 429);
  nextSlot = now + wait + 220;
  if (wait) await new Promise((r) => setTimeout(r, wait));
}

async function get<T>(path: string, params: [string, string][] = [], revalidate = 300): Promise<T> {
  const url = new URL(path, API);
  for (const [k, v] of params) url.searchParams.append(k, v);
  await throttle();
  let res: Response;
  try {
    res = await fetch(url, {
      headers: { "User-Agent": USER_AGENT },
      signal: AbortSignal.timeout(10_000),
      next: { revalidate },
    });
  } catch {
    throw new SourceError("MangaDex tidak bisa dihubungi.");
  }
  if (res.status === 404) throw new SourceError("Data tidak ditemukan di MangaDex.", 404);
  if (res.status === 429) throw new SourceError("MangaDex sedang membatasi permintaan. Coba lagi sebentar.", 429);
  if (!res.ok) throw new SourceError(`MangaDex menolak permintaan (kode ${res.status}).`);
  return (await res.json()) as T;
}

function pick(text: Text | undefined, alts: Text[] = []): string {
  if (!text) return "";
  const all = [text, ...alts];
  for (const lang of LANGS) {
    const found = all.find((t) => t[lang]);
    if (found) return found[lang];
  }
  return Object.values(text)[0] ?? "";
}

const typeOf = (lang?: string): ComicType | null =>
  (Object.keys(ORIGINAL) as ComicType[]).find((t) => ORIGINAL[t].includes(lang ?? "")) ?? null;

/** Sinopsis MangaDex memakai Markdown; ambil teksnya saja (bagian tautan setelah "---" dibuang). */
const plain = (text: string) =>
  text
    .split(/\n\s*(?:---|___|\*\*\*)/)[0]
    .replace(/\[([^\]]*)\]\([^)]*\)/g, "$1")
    .replace(/(\*\*|__|\*)/g, "")
    .trim();

function summary(m: Manga): ComicSummary {
  const file = m.relationships.find((r) => r.type === "cover_art")?.attributes?.fileName;
  return {
    sourceId: "mangadex",
    id: m.id,
    title: pick(m.attributes.title, m.attributes.altTitles) || "Tanpa judul",
    cover: file ? proxied(`https://uploads.mangadex.org/covers/${m.id}/${file}.256.jpg`) : null,
    type: typeOf(m.attributes.originalLanguage),
    status: (m.attributes.status as ComicStatus | undefined) ?? null,
    description: plain(pick(m.attributes.description)),
  };
}

function chapter(c: Chapter): ChapterItem {
  const number = c.attributes.chapter === null ? null : Number(c.attributes.chapter);
  return {
    id: c.id,
    number: number !== null && Number.isFinite(number) ? number : null,
    title: c.attributes.title?.trim() || (c.attributes.chapter ? `Chapter ${c.attributes.chapter}` : "Oneshot"),
    language: c.attributes.translatedLanguage,
    publishedAt: c.attributes.publishAt ?? null,
    group: c.relationships.find((r) => r.type === "scanlation_group")?.attributes?.name ?? null,
    externalUrl: /^https?:\/\//i.test(c.attributes.externalUrl ?? "") ? c.attributes.externalUrl! : null,
  };
}

/** Daftar hanya memuat rating aman; akses langsung lewat ID harus sama ketatnya. */
function requireSafe(rating: string | undefined) {
  if (rating && !RATINGS.includes(rating)) throw new SourceError("Konten ini tidak tersedia.", 404);
}

const genre = (t: Tag): Genre => ({ id: t.id, name: pick(t.attributes.name) });

function requireId(id: string) {
  if (!UUID.test(id)) throw new SourceError("ID tidak sah.", 400);
}

export class MangaDexProvider implements ComicSourceProvider {
  readonly id = "mangadex";
  readonly name = "MangaDex";
  readonly website = "https://mangadex.org";

  async list(filter: ComicFilter = {}): Promise<Paged<ComicSummary>> {
    const page = Math.max(1, Math.floor(filter.page ?? 1) || 1);
    const offset = (page - 1) * PAGE_SIZE;
    if (offset + PAGE_SIZE > MAX_WINDOW) return { items: [], page, hasNext: false };

    const query = filter.query?.trim().slice(0, 100);
    const sort = filter.sort ?? (query ? "relevance" : "latest");
    const order = {
      latest: "latestUploadedChapter",
      popular: "followedCount",
      rating: "rating",
      title: "title",
      relevance: "relevance",
    }[sort];
    const languages = filter.language ? [filter.language] : LANGS;
    const params: [string, string][] = [
      ["limit", String(PAGE_SIZE)],
      ["offset", String(offset)],
      ["includes[]", "cover_art"],
      ["hasAvailableChapters", "true"],
      [`order[${order}]`, sort === "title" ? "asc" : "desc"],
      ...languages.map((l): [string, string] => ["availableTranslatedLanguage[]", l]),
      ...RATINGS.map((r): [string, string] => ["contentRating[]", r]),
    ];
    if (query) params.push(["title", query]);
    if (filter.status) params.push(["status[]", filter.status]);
    if (filter.type) for (const l of ORIGINAL[filter.type]) params.push(["originalLanguage[]", l]);
    for (const g of filter.genres ?? []) if (UUID.test(g)) params.push(["includedTags[]", g]);

    const json = await get<{ data: Manga[]; total: number }>("/manga", params);
    const next = offset + PAGE_SIZE;
    return { items: json.data.map(summary), page, hasNext: next < json.total && next + PAGE_SIZE <= MAX_WINDOW };
  }

  async getStats(comicIds: string[]): Promise<Record<string, ComicStats>> {
    const ids = comicIds.filter((id) => UUID.test(id));
    if (!ids.length) return {};
    const json = await get<{ statistics: Record<string, { rating?: { bayesian?: number }; follows?: number }> }>(
      "/statistics/manga",
      ids.map((id): [string, string] => ["manga[]", id]),
      900,
    );
    return Object.fromEntries(
      Object.entries(json.statistics).map(([id, s]) => [id, { rating: s.rating?.bayesian || null, follows: s.follows ?? null }]),
    );
  }

  async getLatestChapters(comicId: string, count: number, language?: ComicLanguage): Promise<ChapterItem[]> {
    requireId(comicId);
    const languages = language ? [language] : LANGS;
    const json = await get<{ data: Chapter[] }>(
      `/manga/${comicId}/feed`,
      [
        // Lebih dari `count`: nomor yang sama bisa terbit dalam dua bahasa atau oleh beberapa grup.
        ["limit", "10"],
        ["order[readableAt]", "desc"],
        ["includeExternalUrl", "0"],
        ["includeEmptyPages", "0"],
        ...languages.map((l): [string, string] => ["translatedLanguage[]", l]),
        ...RATINGS.map((r): [string, string] => ["contentRating[]", r]),
      ],
      900,
    );
    const seen = new Set<string>();
    return json.data
      .map(chapter)
      .filter((c) => {
        const key = c.number === null ? c.id : String(c.number);
        return !seen.has(key) && !!seen.add(key);
      })
      .slice(0, count);
  }

  async getGenres(): Promise<Genre[]> {
    const json = await get<{ data: Tag[] }>("/manga/tag", [], 86_400);
    return json.data
      .filter((t) => t.attributes.group === "genre")
      .map(genre)
      .sort((a, b) => a.name.localeCompare(b.name));
  }

  async getDetail(comicId: string): Promise<ComicDetail> {
    requireId(comicId);
    const { data } = await get<{ data: Manga }>(`/manga/${comicId}`, [
      ["includes[]", "cover_art"],
      ["includes[]", "author"],
      ["includes[]", "artist"],
    ]);
    requireSafe(data.attributes.contentRating);
    const people = (type: string) =>
      data.relationships.filter((r) => r.type === type).flatMap((r) => r.attributes?.name ?? []);
    return {
      ...summary(data),
      year: data.attributes.year ?? null,
      languages: (data.attributes.availableTranslatedLanguages ?? []).flatMap((l) => l ?? []),
      genres: (data.attributes.tags ?? []).map(genre),
      authors: people("author"),
      artists: people("artist"),
      url: `https://mangadex.org/title/${data.id}`,
    };
  }

  async getChapters(comicId: string, language?: ComicLanguage): Promise<ChapterItem[]> {
    requireId(comicId);
    for (const lang of language ? [language] : LANGS) {
      const chapters = await this.feed(comicId, lang);
      if (chapters.length) return chapters;
    }
    return [];
  }

  async getChapter(chapterId: string): Promise<ChapterInfo> {
    requireId(chapterId);
    const { data } = await get<{ data: Chapter }>(`/chapter/${chapterId}`, [
      ["includes[]", "manga"],
      ["includes[]", "scanlation_group"],
    ]);
    const manga = data.relationships.find((r) => r.type === "manga");
    if (!manga?.id) throw new SourceError("Data tidak ditemukan di MangaDex.", 404);
    requireSafe(manga.attributes?.contentRating);
    return {
      ...chapter(data),
      comicId: manga.id,
      comicTitle: pick(manga.attributes?.title, manga.attributes?.altTitles) || "Tanpa judul",
    };
  }

  private async feed(comicId: string, lang: string): Promise<ChapterItem[]> {
    const out: ChapterItem[] = [];
    for (let offset = 0; offset + FEED_SIZE <= MAX_WINDOW; offset += FEED_SIZE) {
      const json = await get<{ data: Chapter[]; total: number }>(`/manga/${comicId}/feed`, [
        ["limit", String(FEED_SIZE)],
        ["offset", String(offset)],
        ["translatedLanguage[]", lang],
        ["includes[]", "scanlation_group"],
        ["order[chapter]", "desc"],
        ...RATINGS.map((r): [string, string] => ["contentRating[]", r]),
      ]);
      // Chapter tanpa halaman hanya berguna bila ada tautan resminya.
      out.push(...json.data.filter((c) => c.attributes.externalUrl || c.attributes.pages !== 0).map(chapter));
      if (offset + FEED_SIZE >= json.total) break;
    }
    return out;
  }

  // Nama file sampul tidak bisa ditebak dari ID; Pustaka memakai URL yang tersimpan.
  coverFor() {
    return null;
  }

  async getPages(chapterId: string): Promise<ChapterPages> {
    requireId(chapterId);
    // Alamat node hanya berlaku sekitar 15 menit, jadi tidak di-cache.
    const json = await get<{ baseUrl: string; chapter: { hash: string; data: string[]; dataSaver: string[] } }>(
      `/at-home/server/${chapterId}`,
      [],
      0,
    );
    const { hash, data, dataSaver } = json.chapter;
    const url = (quality: string, file: string) => proxied(`${json.baseUrl}/${quality}/${hash}/${file}`);
    if (!data.length) throw new SourceError("Chapter ini tidak memiliki halaman.", 404);
    return {
      sourceId: this.id,
      chapterId,
      pages: data.map((f) => url("data", f)),
      saverPages: dataSaver.map((f) => url("data-saver", f)),
    };
  }
}

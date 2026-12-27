// Filter komik <-> parameter URL. Dipakai server dan client.
import type { ComicFilter, ComicLanguage, ComicSort, ComicStatus, ComicType } from "./sources/types";

export type Params = Record<string, string | string[] | undefined>;

export interface Search {
  q: string;
  genres: string[];
  status: ComicStatus | "";
  type: ComicType | "";
  language: ComicLanguage | "";
  sources: string[];
  sort: ComicSort | "";
  page: number;
}

export const sortLabels: [ComicSort, string][] = [
  ["latest", "Update terbaru"],
  ["popular", "Populer"],
  ["rating", "Rating tertinggi"],
  ["title", "A–Z"],
];

const MAX_PAGE = 500;

const first = (v: string | string[] | undefined) => (Array.isArray(v) ? v[0] : v) ?? "";
const list = (v: string | string[] | undefined) => first(v).split(",").filter(Boolean).slice(0, 15);
const oneOf = <T extends string>(v: string, allowed: readonly T[]): T | "" =>
  (allowed as readonly string[]).includes(v) ? (v as T) : "";

export const pageOf = (v: string | string[] | undefined) =>
  Math.min(MAX_PAGE, Math.max(1, Math.floor(Number(first(v))) || 1));

export function parseSearch(p: Params): Search {
  return {
    q: first(p.q).slice(0, 100),
    genres: list(p.genre),
    status: oneOf(first(p.status), ["ongoing", "completed"] as const),
    type: oneOf(first(p.type), ["manga", "manhwa", "manhua"] as const),
    language: oneOf(first(p.lang), ["id", "en"] as const),
    sources: list(p.source),
    sort: oneOf(first(p.sort), ["latest", "popular", "rating", "title", "relevance"] as const),
    page: pageOf(p.page),
  };
}

export function searchHref(s: Search): string {
  const p = new URLSearchParams();
  if (s.q.trim()) p.set("q", s.q.trim());
  if (s.genres.length) p.set("genre", s.genres.join(","));
  if (s.status) p.set("status", s.status);
  if (s.type) p.set("type", s.type);
  if (s.language) p.set("lang", s.language);
  if (s.sources.length) p.set("source", s.sources.join(","));
  if (s.sort) p.set("sort", s.sort);
  if (s.page > 1) p.set("page", String(s.page));
  const query = p.toString();
  return query ? `/komik?${query}` : "/komik";
}

export const toFilter = (s: Search): ComicFilter => ({
  query: s.q || undefined,
  genres: s.genres,
  status: s.status || undefined,
  type: s.type || undefined,
  language: s.language || undefined,
  sort: s.sort || undefined,
  page: s.page,
});

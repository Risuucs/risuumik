import "server-only";
import { MangaDexProvider } from "./mangadex";
import type { ComicFilter, ComicSourceProvider, ComicSummary, Paged } from "./types";

/** Tambahkan sumber resmi atau milik sendiri di sini. */
export const providers: ComicSourceProvider[] = [new MangaDexProvider()];

export const getProvider = (id: string) => providers.find((p) => p.id === id);

/**
 * Gabungan daftar dari sumber terpilih (kosong = semua), diselang-seling.
 * Sumber yang gagal dilaporkan di `failed`, yang lain tetap tampil.
 * ID genre hanya berlaku untuk satu sumber.
 */
export async function listComics(
  filter: ComicFilter = {},
  sourceIds: string[] = [],
): Promise<Paged<ComicSummary> & { failed: string[] }> {
  const chosen = sourceIds.length ? providers.filter((p) => sourceIds.includes(p.id)) : providers;
  const results = await Promise.allSettled(chosen.map((p) => p.list(filter)));
  const lists = results.map((r) => (r.status === "fulfilled" ? r.value.items : []));
  const items: ComicSummary[] = [];
  for (let i = 0; lists.some((l) => i < l.length); i++) {
    for (const list of lists) if (i < list.length) items.push(list[i]);
  }
  return {
    items,
    page: Math.max(1, filter.page ?? 1),
    hasNext: results.some((r) => r.status === "fulfilled" && r.value.hasNext),
    failed: chosen.filter((_, i) => results[i].status === "rejected").map((p) => p.name),
  };
}

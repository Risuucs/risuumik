import "server-only";
import { KomgaProvider } from "./komga";
import { komgaConfig } from "./komga-config";
import { MangaDexProvider } from "./mangadex";
import type { ComicFilter, ComicSourceProvider, ComicSummary, Paged } from "./types";

const komga = komgaConfig(process.env);

/** Tambahkan sumber resmi atau milik sendiri di sini (lihat README.md). */
export const providers: ComicSourceProvider[] = [new MangaDexProvider(), ...(komga ? [new KomgaProvider(komga)] : [])];

export const getProvider = (id: string) => providers.find((p) => p.id === id);

/** Sumber yang dipakai; ID yang tidak aktif diabaikan, kosong = semua. */
function chosenFrom(sourceIds: string[]) {
  const chosen = providers.filter((p) => sourceIds.includes(p.id));
  return chosen.length ? chosen : providers;
}

/** ID genre hanya berlaku untuk satu sumber: sumber pertama yang dipilih. */
export const genreSource = (sourceIds: string[]) => chosenFrom(sourceIds)[0];

/**
 * Gabungan daftar dari sumber terpilih, diselang-seling.
 * Sumber yang gagal dilaporkan di `failed`, yang lain tetap tampil.
 */
export async function listComics(
  filter: ComicFilter = {},
  sourceIds: string[] = [],
): Promise<Paged<ComicSummary> & { failed: string[]; allFailed: boolean }> {
  const chosen = filter.genres?.length ? [genreSource(sourceIds)] : chosenFrom(sourceIds);
  const results = await Promise.allSettled(chosen.map((p) => p.list(filter)));
  const lists = results.map((r) => (r.status === "fulfilled" ? r.value.items : []));
  const items: ComicSummary[] = [];
  for (let i = 0; lists.some((l) => i < l.length); i++) {
    for (const list of lists) if (i < list.length) items.push(list[i]);
  }
  const failed = chosen.filter((_, i) => results[i].status === "rejected").map((p) => p.name);
  return {
    items,
    page: Math.max(1, filter.page ?? 1),
    hasNext: results.some((r) => r.status === "fulfilled" && r.value.hasNext),
    failed,
    allFailed: failed.length === chosen.length,
  };
}

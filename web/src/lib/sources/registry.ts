import "server-only";
import { KomgaProvider } from "./komga";
import { komgaConfig } from "./komga-config";
import { MangaDexProvider } from "./mangadex";
import type {
  ComicFilter,
  ComicSort,
  ComicSourceProvider,
  ComicStats,
  ComicSummary,
  Paged,
  RankedComic,
  RankingTab,
} from "./types";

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

const RANKING_FALLBACK_SORT: Record<RankingTab, ComicSort> = {
  recommended: "rating",
  daily: "latest",
  weekly: "popular",
  all_time: "popular",
};

function normalizeTitleKey(title: string): string {
  return title.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
}

function interleaveUnique(lists: ComicSummary[][], limit: number): ComicSummary[] {
  if (limit <= 0) return [];
  const seen = new Set<string>();
  const merged: ComicSummary[] = [];
  for (let i = 0; lists.some((l) => i < l.length); i++) {
    for (const list of lists) {
      if (i >= list.length) continue;
      const item = list[i];
      const normalized = normalizeTitleKey(item.title);
      const key = normalized || `${item.sourceId}:${item.id}`;
      if (seen.has(key)) continue;
      seen.add(key);
      merged.push(item);
      if (merged.length >= limit) return merged;
    }
  }
  return merged;
}

async function enrichWithStats(items: ComicSummary[]): Promise<RankedComic[]> {
  if (!items.length) return [];
  const idsBySource = new Map<string, string[]>();
  for (const item of items) {
    const existing = idsBySource.get(item.sourceId);
    if (existing) existing.push(item.id);
    else idsBySource.set(item.sourceId, [item.id]);
  }

  const statsMap = new Map<string, ComicStats>();
  await Promise.allSettled(
    Array.from(idsBySource.entries()).map(async ([sourceId, ids]) => {
      const provider = getProvider(sourceId);
      if (!provider) return;
      const stats = await provider.getStats(ids);
      for (const [id, value] of Object.entries(stats)) {
        statsMap.set(`${sourceId}:${id}`, value);
      }
    }),
  );

  return items.map((item) => {
    const stat = statsMap.get(`${item.sourceId}:${item.id}`);
    return {
      ...item,
      rating: stat?.rating ?? null,
      follows: stat?.follows ?? null,
    };
  });
}

/**
 * Daftar komik Spotlight Beranda dari semua provider aktif (interleave + dedup judul).
 * Aman untuk partial failure dan menghasilkan objek plain serializable.
 */
export async function getSpotlight(limit = 10): Promise<RankedComic[]> {
  const safeLimit = Math.max(0, limit);
  if (safeLimit === 0 || !providers.length) return [];
  const results = await Promise.allSettled(
    providers.map((p) =>
      p.getSpotlight
        ? p.getSpotlight(safeLimit)
        : p.list({ sort: "popular", page: 1 }).then((r) => r.items),
    ),
  );
  const lists = results.map((r) => (r.status === "fulfilled" ? r.value : []));
  const merged = interleaveUnique(lists, safeLimit);
  return enrichWithStats(merged);
}

/**
 * Daftar komik Ranking Beranda per tab dari semua provider aktif (interleave + dedup judul).
 * Aman untuk partial failure dan menghasilkan objek plain serializable.
 */
export async function getRanking(tab: RankingTab, limit = 12): Promise<RankedComic[]> {
  const safeLimit = Math.max(0, limit);
  if (safeLimit === 0 || !providers.length) return [];
  const fallbackSort = RANKING_FALLBACK_SORT[tab];
  const results = await Promise.allSettled(
    providers.map((p) =>
      p.getRanking
        ? p.getRanking(tab, safeLimit)
        : p.list({ sort: fallbackSort, page: 1 }).then((r) => r.items),
    ),
  );
  const lists = results.map((r) => (r.status === "fulfilled" ? r.value : []));
  const merged = interleaveUnique(lists, safeLimit);
  return enrichWithStats(merged);
}

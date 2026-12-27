import type { ChapterItem } from "./sources/types";

export const chapterLabel = (c: ChapterItem) => (c.number === null ? c.title : `Chapter ${c.number}`);

/**
 * Tetangga dari chapter yang sedang dibaca. `list` berurutan terbaru dulu.
 * Nomor yang sama (beda grup) dianggap satu; grup yang sama diutamakan.
 */
export function neighbours(list: ChapterItem[], currentId: string) {
  const groups = new Map<string, ChapterItem[]>();
  for (const c of list) {
    const key = c.number === null ? c.id : String(c.number);
    groups.set(key, [...(groups.get(key) ?? []), c]);
  }
  const ordered = [...groups.values()];
  const at = ordered.findIndex((g) => g.some((c) => c.id === currentId));
  const current = ordered[at]?.find((c) => c.id === currentId);
  const best = (g?: ChapterItem[]) =>
    g?.find((c) => c.group === current?.group && !c.externalUrl) ?? g?.find((c) => !c.externalUrl) ?? g?.[0] ?? null;
  return at < 0
    ? { prev: null, next: null }
    : { prev: best(ordered[at + 1]), next: best(ordered[at - 1]) };
}

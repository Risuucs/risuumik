export type Priority = "high" | "low";

export class QueueTimeout extends Error {}

interface Waiter { deadline: number; go: () => void; fail: (e: Error) => void }

/**
 * Antrean satu giliran per `gap` milidetik dengan dua jalur. Jalur `high` (isi halaman yang dibuka)
 * selalu didahulukan dari `low` (pelengkap kartu). Yang menunggu lebih dari `maxWait` ditolak.
 */
export function createQueue({ gap, maxWait = { high: 8000, low: 12000 } }: { gap: number; maxWait?: Record<Priority, number> }) {
  const lanes: Record<Priority, Waiter[]> = { high: [], low: [] };
  let nextSlot = 0;
  let timer: ReturnType<typeof setTimeout> | undefined;

  function pump() {
    timer = undefined;
    const now = Date.now();
    for (const lane of [lanes.high, lanes.low]) {
      while (lane.length && lane[0].deadline < now) lane.shift()!.fail(new QueueTimeout());
    }
    if (!lanes.high.length && !lanes.low.length) return;
    if (now < nextSlot) {
      timer = setTimeout(pump, nextSlot - now);
      return;
    }
    nextSlot = now + gap;
    (lanes.high.shift() ?? lanes.low.shift())!.go();
    pump();
  }

  function wait(priority: Priority): Promise<void> {
    return new Promise((go, fail) => {
      lanes[priority].push({ deadline: Date.now() + maxWait[priority], go, fail });
      if (!timer) pump();
    });
  }

  /** Dipakai saat sumber membalas 429. */
  wait.pause = (ms: number) => {
    nextSlot = Math.max(nextSlot, Date.now() + ms);
  };
  return wait;
}

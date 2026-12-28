/** Aturan murni keadaan gulir; dipakai header, bottom nav, dan dock. */
const DEADZONE = 10;

export type ScrollState = {
  y: number; anchor: number; direction: "up" | "down"; scrolled: boolean; atBottom: boolean;
};

export const SCROLL_START: ScrollState = { y: 0, anchor: 0, direction: "up", scrolled: false, atBottom: false };

/** `max` = tinggi gulir maksimum (scrollHeight - innerHeight). */
export function nextScroll(prev: ScrollState, scrollY: number, max: number): ScrollState {
  // Pantulan di iOS memberi nilai di luar 0..max.
  const y = Math.max(0, Math.min(scrollY, Math.max(0, max)));
  // Anchor mengikuti titik terjauh searah gerak; arah berbalik setelah melewati deadzone.
  let { anchor, direction } = prev;
  anchor = direction === "down" ? Math.max(anchor, y) : Math.min(anchor, y);
  if (Math.abs(y - anchor) >= DEADZONE) {
    direction = direction === "down" ? "up" : "down";
    anchor = y;
  }
  return { y, anchor, direction, scrolled: y > 40, atBottom: max - y < 80 };
}

export const navHidden = (s: ScrollState, busy: boolean) =>
  !busy && s.y > 60 && s.direction === "down" && !s.atBottom;

export const dockVisible = (s: ScrollState, busy: boolean) =>
  !busy && s.y > 120 && (s.direction === "up" || s.atBottom);

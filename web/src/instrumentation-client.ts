/** Memberi tahu `NavProgress` begitu navigasi dimulai (tautan, router.push/replace). */
export function onRouterTransitionStart(url: string) {
  const to = new URL(url, location.href);
  if (to.pathname + to.search !== location.pathname + location.search) window.dispatchEvent(new Event("risuu:navigate"));
}

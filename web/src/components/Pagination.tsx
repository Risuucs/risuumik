import Link from "next/link";

export function Pagination({ page, hasNext, href }: { page: number; hasNext: boolean; href: (page: number) => string }) {
  if (page === 1 && !hasNext) return null;
  const item = "rounded-full bg-lift px-4 py-2 text-sm font-bold";
  return (
    <nav aria-label="Halaman" className="mt-6 flex items-center justify-center gap-3">
      {page > 1 ? <Link href={href(page - 1)} className={item}>Sebelumnya</Link> : <span className={`${item} opacity-40`}>Sebelumnya</span>}
      <span className="text-sm text-mute">Hal. {page}</span>
      {hasNext ? <Link href={href(page + 1)} className={item}>Berikutnya</Link> : <span className={`${item} opacity-40`}>Berikutnya</span>}
    </nav>
  );
}

import { displayCover } from "@/lib/library";

export function Cover({ url, className }: { url: string | null; className: string }) {
  const src = displayCover(url);
  return (
    <div className={`overflow-hidden rounded-lg border border-line bg-lift ${className}`}>
      {src && (
        // eslint-disable-next-line @next/next/no-img-element
        <img src={src} alt="" loading="lazy" className="size-full object-cover" />
      )}
    </div>
  );
}

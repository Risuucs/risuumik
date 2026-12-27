export function Cover({ src, className }: { src: string | null; className: string }) {
  return (
    <div className={`overflow-hidden rounded-lg border border-line bg-lift ${className}`}>
      {src && (
        // eslint-disable-next-line @next/next/no-img-element
        <img src={src} alt="" loading="lazy" className="size-full object-cover" />
      )}
    </div>
  );
}

import { FadeImage } from "@/components/FadeImage";

export function Cover({ src, className }: { src: string | null; className: string }) {
  return (
    <FadeImage src={src} className={`rounded-lg border border-line ${className}`} />
  );
}

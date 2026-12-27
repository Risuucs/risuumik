import { Code2 } from "lucide-react";
import { titleFor } from "@/lib/level";

/** Badge gelar. `Developer` diberi gaya sendiri, tetap dalam palet biru. */
export function TitleBadge({ level, developer = false }: { level: number; developer?: boolean }) {
  return (
    <span className={`inline-flex shrink-0 items-center gap-1 rounded-full border px-2 py-0.5 text-[11px] font-bold ${developer ? "border-cyan bg-blue text-white" : "border-line bg-lift text-cyan"}`}>
      {developer && <Code2 size={12} aria-hidden />}
      {titleFor(level, developer)}
    </span>
  );
}

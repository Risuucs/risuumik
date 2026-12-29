import { EXP_CHAPTER, EXP_COMMENT, EXP_WEB_REVIEW, levelProgress } from "@/lib/level";

const num = (n: number) => n.toLocaleString("id-ID");

export function LevelBar({ exp, hint = true }: { exp: number; hint?: boolean }) {
  const p = levelProgress(exp);
  const label = p.max ? "MAX" : `${p.current} / ${p.current + p.remaining} EXP`;
  return (
    <div className="mt-4 border-t border-line pt-3 tabular-nums">
      <div className="flex items-baseline justify-between gap-2">
        <p className="font-head text-lg font-extrabold text-cyan">Level {p.level}</p>
        <p className="text-sm font-bold">{label}</p>
      </div>
      <div role="progressbar" aria-label="Progres level" aria-valuemin={0} aria-valuemax={100}
        aria-valuenow={Math.round(p.ratio * 100)} aria-valuetext={label}
        className="mt-1.5 h-3 overflow-hidden rounded-full border border-line bg-bg">
        <div className="exp-fill h-full rounded-full bg-blue" style={{ transform: `scaleX(${p.ratio})` }} />
      </div>
      <p className="mt-1.5 text-xs text-mute">
        Total {num(p.total)} EXP{p.max ? "" : ` · ${p.remaining} EXP lagi ke Level ${p.level + 1}`}
      </p>
      {hint && (
        <p className="mt-1 text-xs text-dim">
          +{EXP_CHAPTER} bab · +{EXP_COMMENT} komentar · +{num(EXP_WEB_REVIEW)} rating web (sekali)
        </p>
      )}
    </div>
  );
}

import { Castle, Code2, Crown, Flag, Gem, Shield, Sparkles, Swords, UserRound } from "lucide-react";
import { badgeFor, type BadgeIcon } from "@/lib/level";

type IconProps = { size: number; className?: string; "aria-hidden": true };

/** Ikon garis yang tidak ada di lucide, dengan gaya goresan yang sama. */
function Line({ size, d, ...props }: IconProps & { d: string }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor"
      strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" {...props}>
      <path d={d} />
    </svg>
  );
}

const ICONS: Record<BadgeIcon, (props: IconProps) => React.ReactNode> = {
  code: Code2,
  person: UserRound,
  shield: Shield,
  flag: Flag,
  fleur: (p) => <Line {...p} d="M12 2c-3 3.5-3 7 0 12 3-5 3-8.5 0-12M10 14C9 9 3 8 3 12.5c0 3 3 3.5 4.5 2M14 14c1-5 7-6 7-1.5 0 3-3 3.5-4.5 2M7 17h10M12 17v5M12 17l-3 4M12 17l3 4" />,
  gem: Gem,
  swords: Swords,
  castle: Castle,
  sparkles: Sparkles,
  crown: Crown,
  imperial: (p) => <Line {...p} d="M7 17 6 8l3.5 3L12 5l2.5 6L18 8l-1 9zM7 21h10M12 2v.01M3.5 10C1 12 1.5 16 4.5 18M20.5 10c2.5 2 2 6-1 8" />,
};

const SIZES = {
  sm: { box: "gap-1 px-1.5 py-px text-[10px]", icon: 11 },
  md: { box: "gap-1 px-2 py-0.5 text-[11px]", icon: 13 },
};

/** Badge gelar untuk semua member. Warna dan ikon diatur di `lib/level.ts`. */
export function TitleBadge({ level, developer, size = "sm" }: {
  level: number | null | undefined; developer?: boolean | null; size?: keyof typeof SIZES;
}) {
  const badge = badgeFor(level, developer);
  const Icon = ICONS[badge.icon];
  return (
    <span className={`inline-flex shrink-0 items-center whitespace-nowrap rounded-full border font-bold text-white ${SIZES[size].box}`}
      style={{ background: badge.background, borderColor: badge.border, boxShadow: badge.glow ? "0 0 8px rgba(250,204,21,.45)" : undefined }}>
      <Icon size={SIZES[size].icon} className="shrink-0" aria-hidden />
      <span className="sr-only">Gelar </span>
      {badge.title}
    </span>
  );
}

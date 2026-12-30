import Link from "next/link";
import { Megaphone, MessageSquare, Star, Trophy, Users } from "lucide-react";

export type CommunityTab = "info" | "obrolan" | "leaderboard" | "ulasan" | "member";

interface NavItem {
  id: CommunityTab;
  label: string;
  icon: typeof Trophy;
}

const GROUPS: { title: string; items: NavItem[] }[] = [
  {
    title: "UTAMA",
    items: [{ id: "leaderboard", label: "Leaderboard", icon: Trophy }],
  },
  {
    title: "INFO",
    items: [{ id: "info", label: "#pengumuman", icon: Megaphone }],
  },
  {
    title: "UMUM",
    items: [{ id: "obrolan", label: "#chat-umum", icon: MessageSquare }],
  },
  {
    title: "LAINNYA",
    items: [
      { id: "ulasan", label: "Ulasan", icon: Star },
      { id: "member", label: "Cari Member", icon: Users },
    ],
  },
];

const FLAT_ITEMS = GROUPS.flatMap((g) => g.items);

export function CommunityShell({ active, children }: { active: CommunityTab; children: React.ReactNode }) {
  return (
    <div className="md:grid md:grid-cols-[220px_1fr] md:gap-5">
      {/* Mobile: horizontal scrollable pills */}
      <nav
        aria-label="Navigasi Komunitas"
        className="mb-4 flex gap-1.5 overflow-x-auto pb-1 md:hidden"
      >
        {FLAT_ITEMS.map(({ id, label, icon: Icon }) => {
          const isActive = active === id;
          return (
            <Link
              key={id}
              href={`/komunitas?tab=${id}`}
              replace
              aria-current={isActive ? "page" : undefined}
              className={`inline-flex shrink-0 items-center gap-1.5 rounded-xl border px-3 py-2 text-sm font-bold transition ${
                isActive
                  ? "border-cyan/50 bg-blue text-white"
                  : "border-line bg-card text-mute hover:text-white"
              }`}
            >
              <Icon size={15} aria-hidden />
              {label}
            </Link>
          );
        })}
      </nav>

      {/* Desktop: sticky Discord-style channel sidebar */}
      <aside className="hidden md:block">
        <nav
          aria-label="Saluran Komunitas"
          className="sticky top-20 space-y-4 rounded-2xl border border-line bg-card p-3"
        >
          {GROUPS.map((group) => (
            <div key={group.title}>
              <p className="mb-1.5 px-2.5 text-[11px] font-extrabold tracking-wider text-dim">
                {group.title}
              </p>
              <ul className="space-y-0.5">
                {group.items.map(({ id, label, icon: Icon }) => {
                  const isActive = active === id;
                  return (
                    <li key={id}>
                      <Link
                        href={`/komunitas?tab=${id}`}
                        replace
                        aria-current={isActive ? "page" : undefined}
                        className={`flex items-center gap-2 rounded-xl px-2.5 py-2 text-sm font-semibold transition ${
                          isActive
                            ? "bg-blue text-white"
                            : "text-mute hover:bg-lift hover:text-white"
                        }`}
                      >
                        <Icon size={16} className="shrink-0" aria-hidden />
                        <span className="truncate">{label}</span>
                      </Link>
                    </li>
                  );
                })}
              </ul>
            </div>
          ))}
        </nav>
      </aside>

      <div key={active} className="enter min-w-0">{children}</div>
    </div>
  );
}

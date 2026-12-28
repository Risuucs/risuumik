"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { BookOpen, Bookmark, LayoutGrid, MessageSquare, User } from "lucide-react";
import { navHidden } from "@/lib/scroll";
import { useBusy, useScrollState } from "@/lib/useScrollState";

export const tabs = [
  ["/", "Home", LayoutGrid],
  ["/komik", "Komik", BookOpen],
  ["/pustaka", "Pustaka", Bookmark],
  ["/komunitas", "Komunitas", MessageSquare],
  ["/profil", "Profil", User],
] as const;

export const isActive = (path: string, href: string) =>
  href === "/" ? path === "/" : path === href || path.startsWith(`${href}/`);

/** Menu di header, hanya layar lebar. */
export function TopNav() {
  const path = usePathname();
  return (
    <nav aria-label="Utama" className="ml-6 hidden gap-1 md:flex">
      {tabs.map(([href, label]) => {
        const active = isActive(path, href);
        return (
          <Link key={href} href={href} aria-current={active ? "page" : undefined}
            className={`press rounded-full px-3 py-2 text-sm font-bold ${active ? "bg-lift text-cyan" : "text-mute hover:text-ink"}`}>
            {label}
          </Link>
        );
      })}
    </nav>
  );
}

/** Pill melayang di bawah, hanya layar HP. */
export function BottomNav() {
  const path = usePathname();
  const hidden = navHidden(useScrollState(), useBusy());
  return (
    <nav aria-label="Utama" className={`fixed inset-x-3 bottom-[calc(0.75rem+env(safe-area-inset-bottom))] z-20 rounded-full border border-line bg-card/85 px-2 backdrop-blur-md motion-safe:transition-transform motion-safe:duration-[240ms] motion-safe:ease-[cubic-bezier(0.22,1,0.36,1)] md:hidden ${hidden ? "translate-y-[calc(100%+1rem+env(safe-area-inset-bottom))] focus-within:translate-y-0" : ""}`}>
      <ul className="flex">
        {tabs.map(([href, label, Icon]) => {
          const active = isActive(path, href);
          return (
            <li key={href} className="min-w-0 flex-1">
              <Link href={href} aria-current={active ? "page" : undefined}
                className={`press flex flex-col items-center gap-0.5 py-2 text-[11px] ${active ? "text-cyan" : "text-mute"}`}>
                <Icon size={20} />
                {label}
                <span className={`slider h-1 w-6 rounded-full bg-blue ${active ? "" : "scale-x-0 opacity-0"}`} />
              </Link>
            </li>
          );
        })}
      </ul>
    </nav>
  );
}

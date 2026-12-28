"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { ArrowUp, Search } from "lucide-react";
import { isActive, tabs } from "./Nav";
import { dockVisible } from "@/lib/scroll";
import { useBusy, useScrollState } from "@/lib/useScrollState";

const item = "press group relative grid size-11 place-items-center rounded-full";

const Tip = ({ children }: { children: string }) => (
  <span aria-hidden className="pointer-events-none absolute bottom-full mb-3 whitespace-nowrap rounded-full border border-line bg-lift px-2.5 py-1 text-xs font-bold text-ink opacity-0 group-hover:opacity-100 group-focus-visible:opacity-100 motion-safe:transition-opacity">
    {children}
  </span>
);

/** Di /komik kolom cari sudah ada, jadi cukup difokuskan. */
function search(e: React.MouseEvent) {
  const field = document.querySelector<HTMLInputElement>('input[aria-label="Cari judul komik"]');
  if (!field) return;
  e.preventDefault();
  field.focus();
}

const toTop = () =>
  window.scrollTo({ top: 0, behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth" });

/** Dock kapsul desktop: muncul saat menggulir naik atau di dasar halaman. */
export function Dock() {
  const path = usePathname();
  const visible = dockVisible(useScrollState(), useBusy());
  return (
    // Wrapper yang memusatkan, kapsul yang bergeser: translateY tidak mengganggu posisi tengah.
    <div className="pointer-events-none fixed inset-x-0 bottom-5 z-40 hidden justify-center md:flex">
      <nav aria-label="Dock" inert={!visible}
        className={`flex items-center gap-1 rounded-full border border-line bg-card/90 p-1.5 shadow-xl shadow-black/40 backdrop-blur-md motion-safe:transition-[transform,opacity] motion-safe:duration-[240ms] motion-safe:ease-[cubic-bezier(0.22,1,0.36,1)] ${visible ? "pointer-events-auto" : "pointer-events-none translate-y-[120%] opacity-0"}`}>
        {tabs.map(([href, label, Icon]) => {
          const active = isActive(path, href);
          return (
            <Link key={href} href={href} aria-label={label} aria-current={active ? "page" : undefined}
              className={`${item} ${active ? "bg-lift text-cyan" : "text-mute hover:text-ink"}`}>
              <Icon size={20} aria-hidden />
              {active && <span aria-hidden className="absolute bottom-1 h-1 w-4 rounded-full bg-blue" />}
              <Tip>{label}</Tip>
            </Link>
          );
        })}
        <span aria-hidden className="mx-1 h-6 w-px bg-line" />
        <Link href="/komik" aria-label="Cari" onClick={search} className={`${item} text-mute hover:text-ink`}>
          <Search size={20} aria-hidden />
          <Tip>Cari</Tip>
        </Link>
        <button type="button" aria-label="Kembali ke atas" onClick={toTop} className={`${item} text-mute hover:text-ink`}>
          <ArrowUp size={20} aria-hidden />
          <Tip>Ke atas</Tip>
        </button>
      </nav>
    </div>
  );
}

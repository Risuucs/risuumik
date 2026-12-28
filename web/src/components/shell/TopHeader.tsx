"use client";
import Image from "next/image";
import Link from "next/link";
import { MessageCircle, Search, User } from "lucide-react";
import { TopNav } from "./Nav";
import { useScrollState } from "@/lib/useScrollState";

const actions = [
  ["/komik", "Cari", Search],
  ["/komunitas", "Komunitas", MessageCircle],
  ["/profil", "Profil", User],
] as const;

const ease = "motion-safe:transition-transform motion-safe:duration-[240ms] motion-safe:ease-[cubic-bezier(0.22,1,0.36,1)]";

export function TopHeader() {
  const { scrolled } = useScrollState();
  return (
    // Tinggi header tetap 56px agar konten tidak lompat; yang menyusut hanya tampilannya (44px).
    <header className="pointer-events-none sticky top-0 z-20">
      <div aria-hidden className={`pointer-events-auto absolute inset-0 border-b border-line ${ease} ${scrolled ? "-translate-y-3 bg-card/90 backdrop-blur-xl" : "bg-card/85 backdrop-blur-md"}`} />
      <div className={`relative mx-auto flex h-14 max-w-5xl items-center gap-2 px-4 *:pointer-events-auto ${ease} ${scrolled ? "-translate-y-1.5" : ""}`}>
        <Link href="/" className={`flex origin-left items-center gap-2 ${ease} ${scrolled ? "scale-90" : ""}`}>
          <Image src="/images/risuumik-logo.jpg" alt="" width={32} height={32} className="rounded-full ring-2 ring-cyan" />
          <b className="font-head text-xl">RisuuMik</b>
          <span className="rounded bg-blue px-1.5 text-[10px] font-bold">WEB</span>
        </Link>
        <TopNav />
        <nav aria-label="Pintasan" className="ml-auto flex">
          {actions.map(([href, label, Icon]) => (
            <Link key={href} href={href} aria-label={label} className="press grid size-11 place-items-center rounded-full text-mute hover:text-cyan">
              <Icon size={22} />
            </Link>
          ))}
        </nav>
      </div>
    </header>
  );
}

import Image from "next/image";
import Link from "next/link";
import { MessageCircle, Search, User } from "lucide-react";
import { TopNav } from "./Nav";

const actions = [
  ["/komik", "Cari", Search],
  ["/komunitas", "Komunitas", MessageCircle],
  ["/profil", "Profil", User],
] as const;

export function TopHeader() {
  return (
    <header className="sticky top-0 z-20 border-b border-line bg-card/85 backdrop-blur-md">
      <div className="mx-auto flex h-14 max-w-5xl items-center gap-2 px-4">
        <Link href="/" className="flex items-center gap-2">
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

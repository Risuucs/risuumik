import Link from "next/link";
import { User } from "lucide-react";
import { loginHref } from "@/lib/auth";

export function Guest({ title, text, next }: { title: string; text: string; next: string }) {
  return (
    <section className="panel mt-4 text-center">
      <span className="mx-auto mb-3 grid size-16 place-items-center rounded-full bg-lift text-mute"><User size={28} /></span>
      <h2 className="font-head text-xl font-extrabold">{title}</h2>
      <p className="my-3 text-sm text-mute">{text}</p>
      <Link href={loginHref(next)} className="btn">Masuk</Link>
    </section>
  );
}

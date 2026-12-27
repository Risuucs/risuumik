import { redirect } from "next/navigation";
import { AuthForm } from "@/components/auth/AuthForm";
import { safeNext } from "@/lib/auth";
import { session } from "@/lib/supabase/server";

export const metadata = { title: "Masuk - RisuuMik" };

type Search = Promise<{ next?: string | string[]; mode?: string | string[]; error?: string | string[]; reset?: string | string[] }>;

export default async function Page({ searchParams }: { searchParams: Search }) {
  const q = await searchParams;
  const next = safeNext(q.next);
  if ((await session()).user) redirect(next);
  return <AuthForm next={next} register={q.mode === "daftar"} failed={q.error === "konfirmasi"} reset={q.reset === "berhasil"} />;
}

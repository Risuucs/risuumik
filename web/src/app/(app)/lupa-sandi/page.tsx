import { redirect } from "next/navigation";
import { ResetForm } from "@/components/auth/ResetForm";
import { safeNext } from "@/lib/auth";
import { session } from "@/lib/supabase/server";

export const metadata = { title: "Lupa kata sandi - RisuuMik", robots: { index: false } };

export default async function Page({ searchParams }: { searchParams: Promise<{ next?: string | string[] }> }) {
  const next = safeNext((await searchParams).next);
  if ((await session()).user) redirect(next);
  return <ResetForm next={next} />;
}

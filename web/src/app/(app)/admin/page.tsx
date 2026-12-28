import { notFound, redirect } from "next/navigation";
import { AdminPanel } from "@/components/admin/AdminPanel";
import { loginHref } from "@/lib/auth";
import { session } from "@/lib/supabase/server";

export const metadata = { title: "Panel Admin - RisuuMik", robots: { index: false, follow: false } };

export default async function Page() {
  const { sb, user } = await session();
  if (!sb || !user) redirect(loginHref("/admin"));
  const { data } = await sb.from("profiles").select("is_developer").eq("id", user.id).single();
  if (!data?.is_developer) notFound();
  return <AdminPanel />;
}

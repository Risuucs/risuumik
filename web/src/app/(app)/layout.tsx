import { Dock } from "@/components/shell/Dock";
import { BottomNav } from "@/components/shell/Nav";
import { TopHeader } from "@/components/shell/TopHeader";
import { db } from "@/lib/public";

export default async function AppLayout({ children }: { children: React.ReactNode }) {
  const release = await db?.from("app_releases").select("apk_universal_url").eq("is_latest", true).maybeSingle();
  const hasApk = Boolean(release?.data?.apk_universal_url);
  return (
    <>
      <TopHeader hasApk={hasApk} />
      <main className="mx-auto max-w-5xl px-4 pb-28 pt-3">{children}</main>
      <BottomNav />
      <Dock />
    </>
  );
}

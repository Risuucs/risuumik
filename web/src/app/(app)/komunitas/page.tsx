import { ScrollReveal } from "@/components/ScrollReveal";
import { Suspense } from "react";
import { SegmentTabs } from "@/components/SegmentTabs";
import { RatingsSkeleton } from "@/components/Skeletons";
import { Chat } from "@/components/community/Chat";
import { MyReview } from "@/components/community/MyReview";
import { LiveStats } from "@/components/Live";
import { Reviews } from "@/components/Reviews";
import { db, type Review, type Stats } from "@/lib/public";

export const metadata = { title: "Komunitas - RisuuMik" };
export const dynamic = "force-dynamic";

const tabs = [["ulasan", "Statistik & Ulasan"], ["obrolan", "Obrolan"]] as const;

export default async function Page({ searchParams }: { searchParams: Promise<{ tab?: string | string[] }> }) {
  const tab = (await searchParams).tab === "obrolan" ? "obrolan" : "ulasan";
  return (
    <>
      <h1 className="mb-3 font-head text-2xl font-extrabold">Komunitas</h1>
      <SegmentTabs label="Komunitas" active={tab} tabs={tabs.map(([id, label]) => ({ id, label, href: `/komunitas?tab=${id}` }))} />
      {tab === "obrolan" ? <Chat /> : <Suspense fallback={<RatingsSkeleton />}><Ratings /></Suspense>}
    </>
  );
}

async function Ratings() {
  const [stats, reviews] = db
    ? await Promise.all([db.from("public_app_stats").select("*").maybeSingle(), db.rpc("list_reviews")])
    : [null, null];
  return (
    <>
      <ScrollReveal><LiveStats initial={(stats?.data ?? null) as Stats | null} /></ScrollReveal>
      <ScrollReveal className="mt-4 max-w-xl"><MyReview /></ScrollReveal>
      <ScrollReveal><Reviews initial={(reviews?.data ?? []) as Review[]} /></ScrollReveal>
    </>
  );
}

import { Suspense } from "react";
import { SegmentTabs } from "@/components/SegmentTabs";
import { RatingsSkeleton } from "@/components/Skeletons";
import { Chat } from "@/components/community/Chat";
import { Leaderboard } from "@/components/community/Leaderboard";
import { MyReview } from "@/components/community/MyReview";
import { Reviews } from "@/components/Reviews";
import { MemberSearch } from "@/components/social/MemberSearch";
import { fetchExpLeaderboard, LEADERBOARD_INITIAL_LIMIT } from "@/lib/community";
import { db, type Review, type Stats } from "@/lib/public";

export const metadata = { title: "Komunitas - RisuuMik" };
export const dynamic = "force-dynamic";

const tabs = [
  ["ulasan", "Ulasan"],
  ["obrolan", "Obrolan"],
  ["leaderboard", "Leaderboard"],
  ["member", "Cari Member"],
] as const;

export default async function Page({ searchParams }: { searchParams: Promise<{ tab?: string | string[] }> }) {
  const asked = (await searchParams).tab;
  const tab = asked === "obrolan" || asked === "leaderboard" || asked === "member" ? asked : "ulasan";
  return (
    <>
      <h1 className="mb-3 font-head text-2xl font-extrabold">Komunitas</h1>
      <SegmentTabs label="Komunitas" active={tab} tabs={tabs.map(([id, label]) => ({ id, label, href: `/komunitas?tab=${id}` }))} />
      {tab === "obrolan" ? <Chat />
        : tab === "leaderboard" ? <Suspense fallback={<p className="py-10 text-center text-sm text-mute">Memuat leaderboard...</p>}><LeaderboardData /></Suspense>
        : tab === "member" ? <MemberSearch />
        : <Suspense fallback={<RatingsSkeleton />}><Ratings /></Suspense>}
    </>
  );
}

async function LeaderboardData() {
  if (!db) return <Leaderboard />;
  const res = await fetchExpLeaderboard(db, { limit: LEADERBOARD_INITIAL_LIMIT, offset: 0, includeDev: false });
  return (
    <Leaderboard
      initialEntries={res.data}
      initialHasMore={res.data.length === LEADERBOARD_INITIAL_LIMIT}
      initialError={Boolean(res.error)}
    />
  );
}

async function Ratings() {
  const [stats, reviews] = db
    ? await Promise.all([db.from("public_app_stats").select("*").maybeSingle(), db.rpc("list_reviews")])
    : [null, null];
  return (
    <Reviews initial={(reviews?.data ?? []) as Review[]}
      summary={{ stats: (stats?.data ?? null) as Stats | null, form: <MyReview /> }} />
  );
}

import { Suspense } from "react";
import { RatingsSkeleton } from "@/components/Skeletons";
import { Announcements } from "@/components/community/Announcements";
import { Chat } from "@/components/community/Chat";
import { CommunityShell, type CommunityTab } from "@/components/community/CommunityShell";
import { Leaderboard } from "@/components/community/Leaderboard";
import { MyReview } from "@/components/community/MyReview";
import { Reviews } from "@/components/Reviews";
import { MemberSearch } from "@/components/social/MemberSearch";
import {
  fetchExpLeaderboard,
  LEADERBOARD_INITIAL_LIMIT,
  type AnnouncementReactionRow,
  type CommunityAnnouncement,
} from "@/lib/community";
import { db, type Review, type Stats } from "@/lib/public";

export const metadata = { title: "Komunitas - RisuuMik" };
export const dynamic = "force-dynamic";

function resolveTab(raw: string | string[] | undefined): CommunityTab {
  if (raw === "info" || raw === "obrolan" || raw === "leaderboard" || raw === "member" || raw === "ulasan") {
    return raw;
  }
  return "ulasan";
}

export default async function Page({ searchParams }: { searchParams: Promise<{ tab?: string | string[] }> }) {
  const tab = resolveTab((await searchParams).tab);
  return (
    <>
      <h1 className="mb-3 font-head text-2xl font-extrabold">Komunitas</h1>
      <CommunityShell active={tab}>
        {tab === "info" ? <Suspense fallback={<p className="py-10 text-center text-sm text-mute">Memuat pengumuman...</p>}><AnnouncementsData /></Suspense>
          : tab === "obrolan" ? <Chat />
          : tab === "leaderboard" ? <Suspense fallback={<p className="py-10 text-center text-sm text-mute">Memuat leaderboard...</p>}><LeaderboardData /></Suspense>
          : tab === "member" ? <MemberSearch />
          : <Suspense fallback={<RatingsSkeleton />}><Ratings /></Suspense>}
      </CommunityShell>
    </>
  );
}

async function AnnouncementsData() {
  if (!db) return <Announcements />;
  const [annRes, rxRes] = await Promise.all([
    db
      .from("community_announcements")
      .select("*")
      .order("is_pinned", { ascending: false })
      .order("created_at", { ascending: false }),
    db.from("announcement_reactions").select("announcement_id,user_id,emoji"),
  ]);
  return (
    <Announcements
      initialAnnouncements={(annRes.data ?? []) as CommunityAnnouncement[]}
      initialReactions={(rxRes.data ?? []) as AnnouncementReactionRow[]}
      initialError={Boolean(annRes.error)}
    />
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

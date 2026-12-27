import Link from "next/link";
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
      <nav aria-label="Komunitas" className="mb-4 grid grid-cols-2 gap-1 rounded-xl bg-card p-1">
        {tabs.map(([id, label]) => (
          <Link key={id} href={`/komunitas?tab=${id}`} replace aria-current={tab === id ? "page" : undefined}
            className={`rounded-lg py-2 text-center text-sm font-bold ${tab === id ? "bg-blue" : "text-mute"}`}>
            {label}
          </Link>
        ))}
      </nav>
      {tab === "obrolan" ? <Chat /> : <Ratings />}
    </>
  );
}

async function Ratings() {
  const [stats, reviews] = db
    ? await Promise.all([db.from("public_app_stats").select("*").maybeSingle(), db.rpc("list_reviews")])
    : [null, null];
  return (
    <>
      <LiveStats initial={(stats?.data ?? null) as Stats | null} />
      <div className="mt-4 max-w-xl"><MyReview /></div>
      <Reviews initial={(reviews?.data ?? []) as Review[]} />
    </>
  );
}

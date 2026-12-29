"use client";
import Link from "next/link";
import { useEffect, useState } from "react";
import { BadgeCheck, ChevronDown, Smartphone, Star, Trash2 } from "lucide-react";
import { ReviewSummary } from "@/components/ReviewSummary";
import { ScrollReveal } from "@/components/ScrollReveal";
import { TitleBadge } from "@/components/TitleBadge";
import { UserAvatar } from "@/components/UserAvatar";
import { handleTag } from "@/lib/identity";
import { adminDelete, useDeveloper } from "@/lib/moderation";
import { profileHref } from "@/lib/social";
import { db, type Review, type Stats } from "@/lib/public";
import { useUser } from "@/lib/useUser";

const PAGE = 6;

function Card({ review: r, onDelete }: { review: Review; onDelete?: () => void }) {
  const href = r.verified ? profileHref(r.tag_code) : null;
  const avatar = <UserAvatar name={r.name} url={r.avatar_url} />;
  const name = <p className="line-clamp-2 break-words font-bold leading-snug">{r.name}</p>;
  return (
    <li className="pop panel flex min-w-0 flex-col gap-3 break-words">
      <div className="flex items-start gap-3">
        {href ? <Link href={href} tabIndex={-1} aria-hidden className="shrink-0">{avatar}</Link> : avatar}
        <div className="min-w-0 flex-1">
          {href ? <Link href={href} className="block">{name}</Link> : name}
          {r.verified && r.handle && <p className="break-words text-sm text-mute">{handleTag(r.handle, r.tag_code ?? "")}</p>}
          {r.verified && r.level != null && (
            <div className="mt-1 flex"><TitleBadge size="sm" level={r.level} developer={r.is_developer} /></div>
          )}
        </div>
        {onDelete && (
          <button type="button" aria-label={`Hapus ulasan ${r.name}`} onClick={onDelete} className="shrink-0 text-mute"><Trash2 size={16} /></button>
        )}
      </div>
      <p aria-label={`${r.rating} dari 5 bintang`} className="flex items-center gap-1">
        {[1, 2, 3, 4, 5].map((n) => (
          <Star key={n} size={16} aria-hidden className={n <= r.rating ? "fill-star text-star" : "text-mute"} />
        ))}
        <b className="ml-1 text-sm text-star">{r.rating.toFixed(1)}</b>
      </p>
      {r.comment && <p className="italic text-mute">&ldquo;{r.comment}&rdquo;</p>}
      {r.verified && (
        <div className="mt-auto flex flex-wrap justify-between gap-x-3 gap-y-1 border-t border-cyan/20 pt-3 text-xs text-mute">
          <span className="flex items-center gap-1"><Smartphone size={14} />Akun RisuuMik</span>
          <span className="flex items-center gap-1"><BadgeCheck size={14} />Terverifikasi</span>
        </div>
      )}
    </li>
  );
}

export function Reviews({ initial, summary }: {
  initial: Review[];
  /** Bila diisi, tampilkan bento statistik + formulir di atas filter. */
  summary?: { stats: Stats | null; form: React.ReactNode };
}) {
  const [loaded, setReviews] = useState(initial);
  // Ulasan yang dihapus moderator tidak muncul lagi walau `initial` masih dari cache.
  const [removed, setRemoved] = useState<string[]>([]);
  const developer = useDeveloper(useUser()?.id);
  const reviews = loaded.filter((r) => !removed.includes(r.id));
  const [filter, setFilter] = useState(0);
  const [all, setAll] = useState(false);

  useEffect(() => setReviews(initial), [initial]);

  // Ulasan dari aplikasi muncul tanpa memuat ulang halaman.
  useEffect(() => {
    if (!db) return;
    const client = db;
    const timer = setInterval(async () => {
      const { data } = await client.rpc("list_reviews");
      if (data) setReviews(data as Review[]);
    }, 30000);
    return () => clearInterval(timer);
  }, []);

  const matched = filter ? reviews.filter((r) => r.rating === filter) : reviews;
  const shown = all ? matched : matched.slice(0, PAGE);
  const chips = [0, 5, 4, 3, 2, 1];

  function pick(n: number) {
    setFilter(n);
    setAll(false);
  }

  async function remove(id: string) {
    if (await adminDelete("review", id)) setRemoved((old) => [...old, id]);
  }

  return (
    <div className={summary ? undefined : "mt-8"}>
      {summary && (
        <ScrollReveal className="grid grid-cols-1 items-stretch gap-4 lg:grid-cols-12">
          <div className="min-w-0 lg:col-span-5">
            <ReviewSummary initial={summary.stats} reviews={reviews} filter={filter} onFilter={pick} />
          </div>
          <div className="min-w-0 lg:col-span-7">{summary.form}</div>
        </ScrollReveal>
      )}
      <div className={`-mx-4 flex gap-2 overflow-x-auto px-4 py-1 [scrollbar-width:none] md:mx-0 md:flex-wrap md:px-0 [&::-webkit-scrollbar]:hidden ${summary ? "mt-5" : ""}`}>
        {chips.map((n) => (
          <button key={n} type="button" aria-pressed={filter === n}
            onClick={() => pick(n)}
            className={`shrink-0 rounded-full border px-4 py-2 text-sm ${filter === n ? "border-blue bg-blue" : "border-cyan/30 text-mute"}`}>
            {n ? `★ ${n} Bintang` : "Semua Ulasan"}
            <span className="ml-2 opacity-80">{n ? reviews.filter((r) => r.rating === n).length : reviews.length}</span>
          </button>
        ))}
      </div>
      {matched.length === 0 ? (
        <p className="mt-5 text-mute">{filter ? "Belum ada ulasan dengan bintang ini." : "Belum ada ulasan. Jadilah yang pertama."}</p>
      ) : (
        <ul className="mt-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {shown.map((r) => <Card key={r.id} review={r} onDelete={developer ? () => remove(r.id) : undefined} />)}
        </ul>
      )}
      {matched.length > PAGE && (
        <button type="button" onClick={() => setAll(!all)} aria-expanded={all}
          className="mx-auto mt-6 flex items-center gap-2 rounded-full border border-cyan/30 px-6 py-3">
          <ChevronDown size={18} className={all ? "rotate-180" : ""} />
          {all ? "Ringkas Ulasan" : `Lihat Semua Ulasan (${matched.length})`}
        </button>
      )}
    </div>
  );
}

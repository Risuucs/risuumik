import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { CalendarDays } from "lucide-react";
import { LevelBar } from "@/components/profile/LevelBar";
import { Connections } from "@/components/social/Connections";
import { ProfileFollow } from "@/components/social/ProfileFollow";
import { ErrorState } from "@/components/States";
import { TitleBadge } from "@/components/TitleBadge";
import { UserAvatar } from "@/components/UserAvatar";
import { handleTag } from "@/lib/identity";
import { accountAge, joinedDate } from "@/lib/level";
import { tagNumber } from "@/lib/social";
import { session } from "@/lib/supabase/server";

// Profil bisa dibuka siapa saja, tetapi tidak didaftarkan ke mesin pencari.
export const metadata: Metadata = { title: "Profil Member - RisuuMik", robots: { index: false } };

interface Profile {
  id: string; username: string; handle: string; tag_code: string; avatar_url: string | null;
  exp: number; level: number; is_developer: boolean; created_at: string;
  followers: number; following: number; friends: number; i_follow: boolean; follows_me: boolean;
}

export default async function Page({ params }: { params: Promise<{ nomor: string }> }) {
  const number = tagNumber((await params).nomor);
  if (number === null) notFound();
  const { sb, user } = await session();
  if (!sb) notFound();
  const found = await sb.rpc("get_profile_by_tag", { p_number: number }).maybeSingle();
  if (found.error) return <ErrorState message="Profil gagal dimuat." />;
  if (!found.data) notFound();
  const p = found.data as Profile;
  const stats = await sb.rpc("get_public_reading_stats", { p_user_id: p.id }).maybeSingle();
  const s = stats.data as { chapters: number; comics: number; minutes: number } | null;
  const numbers = [["Chapter dibaca", s?.chapters ?? "—"], ["Komik dibaca", s?.comics ?? "—"], ["Menit membaca", s?.minutes ?? "—"]];

  return (
    <div className="mx-auto max-w-xl space-y-4">
      <section className="panel">
        <div className="flex items-center gap-4">
          <UserAvatar name={p.username} url={p.avatar_url} size={64} />
          <div className="min-w-0 flex-1">
            <h1 className="break-words font-head text-xl font-extrabold">{p.username}</h1>
            <p className="break-all text-sm text-mute">{handleTag(p.handle, p.tag_code)}</p>
            <div className="mt-1"><TitleBadge size="md" level={p.level} developer={p.is_developer} /></div>
          </div>
        </div>
        <div className="mt-3 flex justify-end">
          <ProfileFollow viewerId={user?.id ?? null} userId={p.id} name={p.username}
            iFollow={p.i_follow} followsMe={p.follows_me} path={`/u/${number}`} />
        </div>
        <LevelBar exp={p.exp} hint={false} />
      </section>
      <Connections key={p.id} userId={p.id} viewerId={user?.id ?? null}
        followers={p.followers} following={p.following} friends={p.friends} />
      <section className="flex items-center gap-3 rounded-2xl border border-line bg-card p-3">
        <CalendarDays className="shrink-0 text-cyan" aria-hidden />
        <div className="min-w-0 flex-1">
          <p className="text-[11px] text-mute">Bergabung</p>
          <p className="truncate font-bold">{joinedDate(p.created_at)}</p>
        </div>
        <div className="text-right">
          <p className="text-[11px] text-mute">Umur akun</p>
          <p className="font-bold text-cyan">{accountAge(p.created_at)}</p>
        </div>
      </section>
      <dl className="grid grid-cols-3 gap-2 text-center tabular-nums">
        {numbers.map(([label, value]) => (
          <div key={label} className="flex min-w-0 flex-col-reverse justify-end rounded-xl border border-line bg-card px-1 py-2.5">
            <dt className="text-[11px] leading-tight text-mute">{label}</dt>
            <dd className="truncate font-bold text-cyan">{value}</dd>
          </div>
        ))}
      </dl>
    </div>
  );
}

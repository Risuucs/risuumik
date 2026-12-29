import { ScrollReveal } from "@/components/ScrollReveal";
import { BanNotice } from "@/components/BanNotice";
import Link from "next/link";
import { Suspense } from "react";
import { CalendarDays, Download, UsersRound, ShieldCheck, Smartphone } from "lucide-react";
import { Guest } from "@/components/auth/Guest";
import { SignOut } from "@/components/auth/SignOut";
import { LevelBar } from "@/components/profile/LevelBar";
import { TitleInfoToggle } from "@/components/profile/TitleInfoToggle";
import { EditProfile } from "@/components/profile/EditProfile";
import { ReaderSettings } from "@/components/profile/ReaderSettings";
import { ErrorState } from "@/components/States";
import { UserAvatar } from "@/components/UserAvatar";
import { handleTag } from "@/lib/identity";
import { profileHref } from "@/lib/social";
import { accountAge, joinedDate } from "@/lib/level";
import { db } from "@/lib/public";
import { providers } from "@/lib/sources/registry";
import { session } from "@/lib/supabase/server";

export const metadata = { title: "Profil - RisuuMik" };

export default async function Page() {
  const { sb, user } = await session();
  const title = <h1 className="mb-3 font-head text-2xl font-extrabold">Profil</h1>;

  if (!sb || !user) {
    return (
      <div className="mx-auto max-w-xl">
        {title}
        <Guest title="Kamu belum masuk" text="Masuk agar bookmark dan riwayat tersinkron antar perangkat." next="/profil" />
        <Suspense><Footer /></Suspense>
      </div>
    );
  }

  const [profile, stats] = await Promise.all([
    sb.from("profiles").select("username, handle, tag_code, avatar_url, exp, is_developer, created_at").eq("id", user.id).single(),
    sb.rpc("my_reading_stats").maybeSingle(),
  ]);
  if (profile.error) {
    return (
      <div className="mx-auto max-w-xl">
        {title}
        <ErrorState message="Profil gagal dimuat." />
        <div className="mt-3"><SignOut /></div>
      </div>
    );
  }
  const p = profile.data as { username: string; handle: string; tag_code: string; avatar_url: string | null; exp: number; is_developer: boolean; created_at: string };
  const s = stats.data as { chapters: number; comics: number; minutes: number } | null;
  const numbers = [["Chapter dibaca", s?.chapters ?? "—"], ["Komik dibaca", s?.comics ?? "—"], ["Menit membaca", s?.minutes ?? "—"]];

  return (
    <div className="mx-auto max-w-xl space-y-4">
      {title}
      <BanNotice userId={user.id} />
      <section className="panel">
        <TitleInfoToggle avatar={<UserAvatar name={p.username} url={p.avatar_url} size={64} />}
          username={p.username} handle={handleTag(p.handle, p.tag_code)} exp={p.exp} developer={p.is_developer} />
        <LevelBar exp={p.exp} />
      </section>
      {profileHref(p.tag_code) && (
        <Link href={profileHref(p.tag_code)!} className="press flex items-center gap-3 rounded-2xl border border-line bg-card p-3 font-bold">
          <UsersRound className="shrink-0 text-cyan" aria-hidden />Profil publik, pengikut & teman
        </Link>
      )}
      {p.is_developer && (
        <Link href="/admin" className="press flex items-center gap-3 rounded-2xl border border-line bg-card p-3 font-bold">
          <ShieldCheck className="shrink-0 text-cyan" aria-hidden />Panel Admin
        </Link>
      )}
      <ScrollReveal>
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
      </ScrollReveal>
      <ScrollReveal index={1}>
        <dl className="grid grid-cols-3 gap-2 text-center tabular-nums">
          {numbers.map(([label, value]) => (
            <div key={label} className="flex min-w-0 flex-col-reverse justify-end rounded-xl border border-line bg-card px-1 py-2.5">
              <dt className="text-[11px] leading-tight text-mute">{label}</dt>
              <dd className="truncate font-bold text-cyan">{value}</dd>
            </div>
          ))}
        </dl>
      </ScrollReveal>
      <EditProfile userId={user.id} name={p.username} handle={p.handle} avatarUrl={p.avatar_url} />
      <ScrollReveal><ReaderSettings sources={providers.map((s) => s.name)} /></ScrollReveal>
      <ScrollReveal><SignOut /></ScrollReveal>
      <Suspense><Footer /></Suspense>
    </div>
  );
}

/** Tautan APK hanya tampil bila rilisnya benar-benar ada. */
async function Footer() {
  const release = await db?.from("app_releases").select("version, apk_universal_url").eq("is_latest", true).maybeSingle();
  return (
    <footer className="mt-6 space-y-3 text-center text-sm text-mute">
      {release?.data?.apk_universal_url && (
        <a href="/api/download?arch=universal" className="inline-flex items-center gap-2 font-bold text-cyan">
          <Download size={16} />Unduh APK Android {release.data.version}
        </a>
      )}
      <p><Link href="/tentang" className="inline-flex items-center gap-2 underline"><Smartphone size={14} />Tentang aplikasi</Link></p>
      <p className="text-xs text-dim">RisuuMik menampilkan konten dari sumber pihak ketiga dan tidak menyimpan file komik sendiri.</p>
    </footer>
  );
}

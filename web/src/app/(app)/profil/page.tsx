import Link from "next/link";
import { Download, Smartphone } from "lucide-react";
import { Guest } from "@/components/auth/Guest";
import { SignOut } from "@/components/auth/SignOut";
import { EditProfile } from "@/components/profile/EditProfile";
import { ReaderSettings } from "@/components/profile/ReaderSettings";
import { ErrorState } from "@/components/States";
import { db } from "@/lib/public";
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
        <Footer />
      </div>
    );
  }

  const [profile, stats] = await Promise.all([
    sb.from("profiles").select("username, tag_code, avatar_url, exp, level, streak_days, pet_name").eq("id", user.id).single(),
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
  const p = profile.data as { username: string; tag_code: string; avatar_url: string | null; exp: number; level: number; streak_days: number; pet_name: string };
  const s = stats.data as { chapters: number; comics: number; minutes: number } | null;
  const numbers = [["Level", p.level], ["EXP", p.exp], ["Streak", `${p.streak_days} hr`], ["Chapter", s?.chapters ?? "—"], ["Komik", s?.comics ?? "—"], ["Menit", s?.minutes ?? "—"]];

  return (
    <div className="mx-auto max-w-xl space-y-4">
      {title}
      <section className="panel flex items-center gap-4">
        <div className="grid size-16 shrink-0 place-items-center overflow-hidden rounded-full bg-blue text-2xl font-bold">
          {p.avatar_url ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img src={p.avatar_url} alt="" className="size-full object-cover" />
          ) : (
            (Array.from(p.username)[0] ?? "?").toUpperCase()
          )}
        </div>
        <div className="min-w-0">
          <p className="truncate font-head text-xl font-extrabold">{p.username}</p>
          <p className="truncate text-sm text-mute">@{p.username} {p.tag_code}</p>
        </div>
      </section>
      <dl className="grid grid-cols-3 gap-2 text-center">
        {numbers.map(([label, value]) => (
          <div key={label} className="flex min-w-0 flex-col-reverse rounded-xl border border-line bg-card p-2.5">
            <dt className="text-[11px] text-mute">{label}</dt>
            <dd className="truncate font-bold text-cyan">{value}</dd>
          </div>
        ))}
      </dl>
      <EditProfile userId={user.id} username={p.username} petName={p.pet_name} />
      <ReaderSettings />
      <SignOut />
      <Footer />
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

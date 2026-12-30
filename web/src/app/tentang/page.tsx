import Image from "next/image";
import Link from "next/link";
import { Download } from "lucide-react";
import { LiveStats, ReviewForm } from "@/components/Live";
import { Reviews } from "@/components/Reviews";
import { Features, Preview } from "@/components/Tabs";
import { db, type Review, type Stats } from "@/lib/public";

export const dynamic = "force-dynamic";
export const metadata = { title: "Aplikasi Android RisuuMik" };

async function load() {
  if (!db) return { release: null, stats: null, reviews: [] as Review[] };
  const [release, stats, reviews] = await Promise.all([
    db.from("app_releases").select("*").eq("is_latest", true).maybeSingle(),
    db.from("public_app_stats").select("*").maybeSingle(),
    db.rpc("list_reviews"),
  ]);
  return { release: release.data, stats: stats.data as Stats | null, reviews: (reviews.data ?? []) as Review[] };
}

const logo = "/images/risuumik-logo.jpg";

export default async function About() {
  const { release, stats, reviews } = await load();
  const nav = [["stats", "Statistik"], ["preview", "Preview"], ["extensions", "Sumber"], ["features", "Fitur"]];

  return (
    <>
      <header className="sticky top-0 z-10 border-b border-line bg-card/85 backdrop-blur-md">
        <nav className="mx-auto flex max-w-5xl items-center gap-4 px-4 py-3">
          <Image src={logo} alt="" width={40} height={40} className="rounded-full ring-2 ring-cyan" />
          <b className="font-head text-xl">RisuuMik</b>
          {release && <span className="rounded bg-blue px-2 text-sm">{release.version}</span>}
          <div className="ml-auto hidden gap-5 text-mute md:flex">
            <Link href="/">Baca komik</Link>
            {nav.map(([id, label]) => <a key={id} href={`#${id}`}>{label}</a>)}
          </div>
          <a href={release?.apk_universal_url ? "/api/download?arch=universal" : "#download"} className="btn ml-auto !py-2 md:ml-0">Download APK</a>
        </nav>
      </header>

      <main>
        <section id="download" className="tone">
          <div className="wrap grid items-center gap-10 md:grid-cols-[1.3fr_1fr]">
            <div>
              <h1 className="font-head text-4xl font-extrabold leading-tight sm:text-6xl">Baca manga, manhwa, dan komik di satu aplikasi</h1>
              <p className="my-5 max-w-prose text-mute">Banyak sumber, bisa offline, dan pet yang tumbuh bersama bacaanmu.</p>
              <div className="flex flex-col items-start gap-3">
                {release?.apk_universal_url ? (
                  <a href="/api/download?arch=universal" className="btn w-full max-w-xs"><Download size={18} />Download risuumik.apk</a>
                ) : (
                  <button disabled className="btn w-full max-w-xs">risuumik.apk: Segera Hadir</button>
                )}
              </div>
              <details className="mt-4 text-mute">
                <summary className="cursor-pointer">Cara memasang APK</summary>
                <p className="mt-2">Buka file APK, lalu izinkan pemasangan dari browser saat diminta. Jika Play Protect memperingatkan, pastikan file berasal dari halaman ini sebelum melanjutkan.</p>
              </details>
            </div>
            <Image src={logo} alt="Risuu, maskot RisuuMik" width={640} height={640} priority
              className="rotate-2 rounded-2xl border-4 border-ink shadow-[12px_12px_0_#2563EB]" />
          </div>
        </section>

        <section className="wrap">
          <h2 className="h2">Temui Risuu, teman bacamu</h2>
          <p className="max-w-prose text-mute">Selesaikan chapter untuk mendapat 20 EXP, sampai 50 chapter per hari. Kamu naik level tiap 100 EXP, pet tiap 500 EXP.</p>
        </section>

        <section id="stats" className="wrap">
          <h2 className="h2">Statistik dan ulasan</h2>
          <LiveStats initial={stats} />
          <div className="mt-5 max-w-xl">
            <ReviewForm />
          </div>
          <Reviews initial={reviews} />
        </section>

        <section id="preview" className="wrap"><h2 className="h2">Isi aplikasi</h2><Preview /></section>

        <section id="extensions" className="wrap">
          <h2 className="h2">Sumber bawaan</h2>
          <div className="flex flex-wrap gap-2">
            {["MangaDex"].map((s) => (
              <span key={s} className="rounded-full border border-cyan/30 px-4 py-2">{s}</span>
            ))}
          </div>
          <p className="mt-4 text-mute">Sumber lain yang resmi atau milik sendiri bisa ditambahkan lewat impor konfigurasi.</p>
        </section>

        <section id="features" className="wrap"><h2 className="h2">Fitur</h2><Features /></section>
      </main>

      <footer className="border-t border-cyan/20">
        <div className="wrap text-sm text-mute">
          <a href={release?.apk_universal_url ? "/api/download?arch=universal" : "#download"} className="btn mb-5">Download APK</a>
          <p>RisuuMik menampilkan konten dari sumber pihak ketiga dan tidak menyimpan file komik di server sendiri. Hak cipta tetap milik pemiliknya.</p>
        </div>
      </footer>
    </>
  );
}

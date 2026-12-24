"use client";
import { useState } from "react";

const screens: Record<string, string[]> = {
  Beranda: ["Terakhir dibaca", "Global chat", "Update komik terbaru"],
  Jadwal: ["Kalender 7 hari", "Jam rilis", "Tertunda dan hiatus"],
  Riwayat: ["Lanjutkan membaca", "Daftar per tanggal", "Hapus banyak sekaligus"],
  "Detail komik": ["Favorit dan unduh", "Ganti sumber", "Daftar chapter"],
  Reader: ["Scroll atau per halaman", "Auto-scroll", "Komentar chapter"],
  "Profil & Pet": ["Level dan EXP", "Kelola Pet", "Foto profil"],
};
const features = [
  ["Baca", "Mode webtoon dan manga", "Scroll vertikal atau geser per halaman, dengan zoom."],
  ["Baca", "Unduh untuk offline", "Simpan chapter dan baca tanpa internet."],
  ["Sumber", "Ganti sumber sekali ketuk", "Pindah server untuk judul yang sama."],
  ["Sumber", "DNS-over-HTTPS", "Membantu saat DNS operator memblokir situs sumber."],
  ["Komunitas & Pet", "Global chat dan komentar", "Ngobrol dengan pembaca lain setelah login."],
  ["Komunitas & Pet", "Pet Risuu", "Pet naik level setiap kamu selesai membaca."],
];

function Bar({ tabs, active, set }: { tabs: string[]; active: string; set: (t: string) => void }) {
  return (
    <div className="mb-5 flex flex-wrap gap-2">
      {tabs.map((t) => (
        <button key={t} onClick={() => set(t)} aria-pressed={active === t}
          className={`rounded-full px-4 py-2 text-sm font-bold ${active === t ? "bg-blue" : "bg-lift text-mute"}`}>
          {t}
        </button>
      ))}
    </div>
  );
}

export function Preview() {
  const [tab, setTab] = useState("Beranda");
  return (
    <>
      <Bar tabs={Object.keys(screens)} active={tab} set={setTab} />
      <div className="mx-auto w-64 space-y-3 rounded-[2rem] border-4 border-lift bg-card p-4">
        <p className="font-head text-xl font-bold">{tab}</p>
        {screens[tab].map((s) => <div key={s} className="rounded-lg bg-lift p-4 text-sm">{s}</div>)}
        <p className="text-center text-xs text-mute">Ilustrasi, bukan tangkapan layar</p>
      </div>
    </>
  );
}

export function Features() {
  const [tab, setTab] = useState("Semua");
  return (
    <>
      <Bar tabs={["Semua", "Baca", "Sumber", "Komunitas & Pet"]} active={tab} set={setTab} />
      <div className="grid gap-x-8 sm:grid-cols-2">
        {features.filter((f) => tab === "Semua" || f[0] === tab).map(([, title, text]) => (
          <div key={title} className="border-t border-cyan/20 py-4">
            <h3 className="font-head text-xl font-bold">{title}</h3>
            <p className="text-mute">{text}</p>
          </div>
        ))}
      </div>
    </>
  );
}

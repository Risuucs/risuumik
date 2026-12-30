"use client";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { Info, Megaphone, X } from "lucide-react";
import { isExcluded, isReviewTab, rememberDismissed, wasDismissed } from "@/lib/announcement";

const storage = () => window.sessionStorage;

/** Pengumuman sekali per tab. Dipasang di layout akar agar berlaku lintas halaman. */
export function AnnouncementModal() {
  const pathname = usePathname();
  // null = belum dicek; server dan render pertama tidak menampilkan apa pun.
  const [dismissed, setDismissed] = useState<boolean | null>(null);

  useEffect(() => setDismissed(wasDismissed(storage)), []);

  if (dismissed !== false || isExcluded(pathname)) return null;
  return <Popup pathname={pathname} onDismiss={() => { rememberDismissed(storage); setDismissed(true); }} />;
}

function Popup({ pathname, onDismiss }: { pathname: string; onDismiss: () => void }) {
  const router = useRouter();
  const ref = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    // Lapisan teratas peramban: di atas header, nav bawah, dan Dock.
    if (!ref.current?.open) ref.current?.showModal();
    // showModal memfokuskan tombol pertama (×). Fokus dipindah ke panel agar tidak ada ring saat dibuka.
    ref.current?.focus();
    const before = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      document.body.style.overflow = before;
    };
  }, []);

  function toReviews() {
    onDismiss();
    if (!isReviewTab(pathname, window.location.search)) router.push("/komunitas?tab=ulasan");
  }

  return (
    <dialog ref={ref} tabIndex={-1} aria-modal="true" aria-labelledby="pengumuman-judul" aria-describedby="pengumuman-isi"
      onCancel={(e) => { e.preventDefault(); onDismiss(); }} onClose={onDismiss}
      // Klik pada elemen dialog sendiri berarti klik di backdrop: isinya dibungkus div penuh.
      onClick={(e) => { if (e.target === e.currentTarget) onDismiss(); }}
      className="m-auto max-h-[calc(100dvh-2rem)] w-[calc(100%-2rem)] max-w-lg overflow-y-auto rounded-2xl border border-line bg-card p-0 text-ink focus:outline-none backdrop:bg-black/60 backdrop:backdrop-blur-sm">
      <div className="space-y-4 p-5 sm:p-6">
        <div className="flex items-center gap-3">
          <span className="grid size-9 shrink-0 place-items-center rounded-xl border border-[#60A5FA]/20 bg-blue/15 text-cyan">
            <Megaphone size={18} aria-hidden />
          </span>
          <div className="flex min-w-0 flex-1 flex-col items-start gap-1 sm:flex-row sm:items-center sm:gap-2.5">
            <h2 id="pengumuman-judul" className="font-head text-lg font-extrabold leading-tight">Pengumuman</h2>
            {/* Nilai ditulis langsung: `blue` di tailwind.config hanya satu warna, tanpa skala 300-500. */}
            <span className="whitespace-nowrap rounded-full border border-[#60A5FA]/20 bg-[#3B82F6]/10 px-2.5 py-0.5 text-[11px] font-bold text-[#93C5FD]">
              Tahap Pengembangan
            </span>
          </div>
          {/* after: memperluas area sentuh menjadi 44px. */}
          <button type="button" aria-label="Tutup pengumuman" onClick={onDismiss}
            className="relative grid size-9 shrink-0 place-items-center rounded-xl border border-line bg-white/5 text-mute after:absolute after:-inset-1 hover:text-ink focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-cyan">
            <X size={18} aria-hidden />
          </button>
        </div>
        <div id="pengumuman-isi" className="space-y-4 text-pretty text-sm leading-relaxed">
          {/* nowrap: baris terakhir tidak pernah berisi satu kata. */}
          <p>Web masih dalam tahap pengembangan. Kritik dan saran silakan tuliskan di tab <span className="whitespace-nowrap">Komunitas &gt; Ulasan.</span></p>
          <div className="flex items-start gap-2.5 rounded-xl border border-[#60A5FA]/20 bg-lift p-3 text-mute">
            <Info size={16} aria-hidden className="mt-[3px] shrink-0 text-[#93C5FD]" />
            <p>Koleksi komik di versi APK lebih lengkap karena mendukung lebih banyak sumber. Unduh versi APK untuk pilihan bacaan yang lebih lengkap — daftar komik di web juga akan dilengkapi secara bertahap <span className="whitespace-nowrap">(Coming Soon).</span></p>
          </div>
        </div>
        <div className="flex flex-col-reverse gap-2.5 sm:grid sm:grid-cols-2 sm:gap-3">
          <button type="button" onClick={toReviews}
            className="h-11 shrink-0 rounded-xl border border-line bg-lift px-3 text-sm font-semibold focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan">
            Ke Komunitas &gt; Ulasan
          </button>
          <button type="button" onClick={onDismiss} className="btn h-11 shrink-0 py-0 text-sm font-semibold">Mengerti</button>
        </div>
      </div>
    </dialog>
  );
}

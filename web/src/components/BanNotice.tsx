"use client";
import { useEffect, useRef, useState } from "react";
import { Lock } from "lucide-react";
import { type Ban, dateTime, formatRemainingBan, isBanExpired } from "@/lib/ban";
import { useBan } from "@/lib/moderation";

/** Sisa waktu ikut berjalan selama halaman terbuka. */
function useNow() {
  const [now, setNow] = useState(Date.now);
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 15_000);
    return () => clearInterval(timer);
  }, []);
  return now;
}

const lockIcon = (
  <span className="grid size-10 shrink-0 place-items-center rounded-full bg-red-500/15 text-red-300">
    <Lock size={20} aria-hidden />
  </span>
);

function Details({ ban, now }: { ban: Ban; now: number }) {
  if (ban.until === undefined) return <p className="text-sm text-mute">Detail blokir belum bisa dimuat.</p>;
  return (
    <dl className="space-y-1 rounded-xl bg-lift p-3 text-sm">
      <div>
        <dt className="sr-only">Waktu blokir</dt>
        <dd className="font-bold text-amber-300">
          {ban.until ? formatRemainingBan(ban.until, now) : "Permanen"}
        </dd>
        {ban.until && <dd className="text-mute">Sampai {dateTime(ban.until)}</dd>}
      </div>
      {ban.reason && (
        <div className="flex gap-1">
          <dt className="shrink-0 text-mute">Alasan:</dt>
          <dd className="min-w-0 break-words">{ban.reason}</dd>
        </div>
      )}
    </dl>
  );
}

/** Kartu status di Profil. Akun normal tidak melihat apa pun. */
export function BanNotice({ userId }: { userId: string }) {
  const { ban } = useBan(userId);
  const now = useNow();
  if (!ban || isBanExpired(ban.until, now)) return null;
  return (
    <section aria-labelledby="blokir-judul" className="pop space-y-3 rounded-2xl border border-red-400/40 bg-red-500/10 p-4">
      <div className="flex items-center gap-3">
        {lockIcon}
        <h2 id="blokir-judul" className="font-head text-lg font-extrabold text-red-300">Akun Diblokir</h2>
      </div>
      <Details ban={ban} now={now} />
      <p className="text-sm text-mute">
        Akses mengirim obrolan, komentar, dan ulasan sedang dibatasi. Kamu tetap bisa membaca komik dan mengelola profil.
      </p>
    </section>
  );
}

/** Pengingat tipis di dekat formulir kirim. */
export function BanHint({ ban }: { ban: Ban | null }) {
  const now = useNow();
  if (!ban || isBanExpired(ban.until, now)) return null;
  return (
    <p className="mt-3 flex items-center gap-2 rounded-xl border border-red-400/30 bg-red-500/10 px-3 py-2 text-xs text-red-300">
      <Lock size={14} aria-hidden className="shrink-0" />
      <span>Akun diblokir{ban.until !== undefined && ` · ${formatRemainingBan(ban.until, now)}`}</span>
    </p>
  );
}

/** Popup saat kiriman ditolak. Isian pengguna tidak disentuh. */
export function BannedDialog({ ban, onClose }: { ban: Ban; onClose: () => void }) {
  const ref = useRef<HTMLDialogElement>(null);
  const now = useNow();
  useEffect(() => {
    if (!ref.current?.open) ref.current?.showModal();
  }, []);
  return (
    <dialog ref={ref} role="alertdialog" aria-modal="true" aria-labelledby="popup-blokir-judul" aria-describedby="popup-blokir-isi"
      onCancel={(e) => { e.preventDefault(); onClose(); }} onClose={onClose}
      // Klik pada elemen dialog sendiri berarti klik di backdrop: isinya dibungkus div penuh.
      onClick={(e) => { if (e.target === e.currentTarget) onClose(); }}
      className="m-auto max-h-[90dvh] w-[min(92vw,24rem)] overflow-y-auto rounded-2xl border border-line bg-card p-0 text-ink backdrop:bg-black/70">
      <div className="space-y-3 p-5 text-center">
        <div className="flex justify-center">{lockIcon}</div>
        <h2 id="popup-blokir-judul" className="font-head text-xl font-extrabold text-red-300">Akun Diblokir</h2>
        <p id="popup-blokir-isi" className="text-sm text-mute">
          Akses pesan kamu sedang dibatasi sehingga belum bisa mengirim obrolan, komentar, atau ulasan.
        </p>
        <div className="text-left"><Details ban={ban} now={now} /></div>
        <button type="button" autoFocus onClick={onClose} className="btn w-full">Mengerti</button>
      </div>
    </dialog>
  );
}

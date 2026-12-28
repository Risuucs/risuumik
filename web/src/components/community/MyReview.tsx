"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { Star } from "lucide-react";
import { ReviewForm } from "@/components/Live";
import { loginHref } from "@/lib/auth";
import { EXP_WEB_REVIEW } from "@/lib/level";
import { BanHint, BannedDialog } from "@/components/BanNotice";
import { useBan } from "@/lib/moderation";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

/** Member: ulasan terverifikasi lewat database. Tamu: formulir lama. */
export function MyReview() {
  const user = useUser();
  if (user === undefined) return <div className="skeleton h-40 rounded-2xl" />;
  if (!user) {
    return (
      <>
        <ReviewForm />
        <p className="mt-2 text-sm text-mute">
          <Link href={loginHref("/komunitas")} className="font-bold text-cyan">Masuk</Link> agar ulasanmu berbadge Pengguna.
        </p>
      </>
    );
  }
  return <MemberForm key={user.id} userId={user.id} />;
}

function MemberForm({ userId }: { userId: string }) {
  const router = useRouter();
  const { ban, alert, blocked, close } = useBan(userId);
  const [rating, setRating] = useState(0);
  const [comment, setComment] = useState("");
  const [mine, setMine] = useState(false);
  const [busy, setBusy] = useState(true);
  const [message, setMessage] = useState("");

  useEffect(() => {
    supabase()?.rpc("my_app_review").maybeSingle().then(({ data }) => {
      const row = data as { rating: number; comment: string | null } | null;
      if (row) {
        setMine(true);
        setRating(row.rating);
        setComment(row.comment ?? "");
      }
      setBusy(false);
    });
  }, []);

  async function run(remove: boolean) {
    const sb = supabase();
    if (!sb) return;
    setBusy(true);
    const { data, error } = remove
      ? await sb.rpc("delete_app_review")
      : await sb.rpc("submit_web_review", { p_rating: rating, p_comment: comment });
    if (error) {
      setMessage((await blocked(error)) ? "Ulasan tidak terkirim." : error.message.includes("terlalu_sering") ? "Terlalu sering mengubah ulasan. Coba lagi nanti." : "Ulasan gagal disimpan.");
    } else {
      setMine(!remove);
      if (remove) {
        setRating(0);
        setComment("");
      }
      const bonus = (data as { awarded?: boolean } | null)?.awarded ? ` +${EXP_WEB_REVIEW.toLocaleString("id-ID")} EXP` : "";
      setMessage(remove ? "Ulasan dihapus." : `Ulasan tersimpan.${bonus}`);
      router.refresh();
    }
    setBusy(false);
  }

  return (
    <>
    <form onSubmit={(e) => { e.preventDefault(); run(false); }} className="panel space-y-3">
      <p className="font-bold">{mine ? "Ulasanmu" : "Beri ulasan"}</p>
      {!mine && <p className="text-xs text-mute">Ulasan pertama dari web memberi +{EXP_WEB_REVIEW.toLocaleString("id-ID")} EXP, sekali per akun.</p>}
      <div className="flex gap-1">
        {[1, 2, 3, 4, 5].map((n) => (
          <button key={n} type="button" onClick={() => setRating(n)} aria-label={`${n} bintang`} aria-pressed={rating === n}>
            <Star className={n <= rating ? "fill-star text-star" : "text-mute"} />
          </button>
        ))}
      </div>
      <textarea value={comment} onChange={(e) => setComment(e.target.value)} maxLength={300} rows={3}
        placeholder="Ceritakan pendapatmu" aria-label="Komentar" className="w-full rounded-xl border border-line bg-bg p-3" />
      <BanHint ban={ban} />
      <div className="flex gap-3">
        <button className="btn" disabled={busy || !rating}>Kirim ulasan</button>
        {mine && <button type="button" disabled={busy} onClick={() => run(true)} className="text-sm text-mute underline">Hapus</button>}
      </div>
      <p role="status" className="text-sm text-mute">{message}</p>
    </form>
    {alert && <BannedDialog ban={alert} onClose={close} />}
    </>
  );
}

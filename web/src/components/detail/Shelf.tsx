"use client";
import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { Bookmark } from "lucide-react";
import { loginHref } from "@/lib/auth";
import { categories, sourceCover, type Category } from "@/lib/library";
import { load, save } from "@/lib/storage";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

interface Entry { bookmark: boolean; status: Category | "" }
const empty: Entry = { bookmark: false, status: "" };

interface Props { sourceId: string; comicId: string; title: string; cover: string | null }

/**
 * Masuk: satu baris `user_favorites` (ada = bookmark, `category` = status baca).
 * Tamu: tersimpan di perangkat ini, dan dipindahkan ke akun saat komiknya dibuka setelah masuk.
 */
export function Shelf({ sourceId, comicId, title, cover }: Props) {
  const user = useUser();
  const key = `shelf:${sourceId}:${comicId}`;
  const [entry, setEntry] = useState<Entry>(empty);
  const [busy, setBusy] = useState(true);
  const [message, setMessage] = useState("");
  const saving = useRef(false);

  const table = () => supabase()!.from("user_favorites");
  const match = { user_id: user?.id, source_id: sourceId, comic_slug: comicId };
  const row = (category?: Category) => ({
    ...match, comic_title: title, cover_url: sourceCover(cover), ...(category && { category }),
  });
  const upsert = (category?: Category) => table().upsert(row(category), { onConflict: "user_id,source_id,comic_slug" });

  useEffect(() => {
    if (user === undefined) return;
    let stale = false;
    // Versi Tahap 3 memakai "done"; di database namanya "completed".
    const saved = load<{ bookmark?: boolean; status?: string }>(key, {});
    const guest: Entry = {
      bookmark: !!saved.bookmark,
      status: saved.status === "done" ? "completed" : ((saved.status as Category | undefined) ?? ""),
    };
    setMessage("");
    if (!user) {
      setEntry(guest);
      setBusy(false);
      return;
    }
    setBusy(true);
    (async () => {
      const found = await table().select("category").match(match).maybeSingle();
      let category = (found.data?.category ?? "") as Category | "";
      let error = found.error;
      if (!error && !found.data && (guest.bookmark || guest.status)) {
        category = guest.status || "reading";
        error = (await upsert(category)).error;
      }
      if (stale) return;
      if (error) setMessage("Pustaka gagal dimuat.");
      else {
        setEntry({ bookmark: !!category, status: category });
        try {
          localStorage.removeItem(key);
        } catch {
          // Tidak apa-apa bila tidak bisa dihapus.
        }
      }
      setBusy(!!error);
    })();
    return () => {
      stale = true;
    };
    // Hanya akun atau komik yang berganti yang memuat ulang.
  }, [user, key]); // eslint-disable-line react-hooks/exhaustive-deps

  async function update(next: Entry) {
    // Tombol tetap terang selama menyimpan; ketukan berikutnya diabaikan sampai selesai.
    if (saving.current) return;
    const before = entry;
    setEntry(next);
    setMessage("");
    if (!user) return save(key, next);
    saving.current = true;
    const { error } = next.bookmark ? await upsert(next.status || undefined) : await table().delete().match(match);
    saving.current = false;
    if (error) {
      setEntry(before);
      setMessage("Gagal menyimpan. Coba lagi.");
    }
  }

  const box = "w-full rounded-xl border bg-card px-3 py-3 text-sm font-bold disabled:opacity-50";
  return (
    <div>
      <div className="grid grid-cols-2 gap-2">
        <button type="button" disabled={busy} aria-pressed={entry.bookmark}
          onClick={() => update(entry.bookmark ? empty : { bookmark: true, status: "reading" })}
          className={`${box} flex items-center justify-center gap-2 ${entry.bookmark ? "border-cyan text-cyan" : "border-line"}`}>
          <Bookmark key={String(entry.bookmark)} size={16} className={entry.bookmark ? "pop fill-cyan" : ""} />
          {entry.bookmark ? "Tersimpan" : "Bookmark"}
        </button>
        {/* Status disimpan di baris bookmark, jadi memilih status ikut mem-bookmark. */}
        <select aria-label="Status Baca" disabled={busy} value={entry.status}
          onChange={(e) => update({ bookmark: true, status: e.target.value as Category })}
          className={`${box} text-center ${entry.status ? "border-cyan text-cyan" : "border-line"}`}>
          {!entry.status && <option value="">Status Baca</option>}
          {Object.entries(categories).map(([v, label]) => <option key={v} value={v}>{label}</option>)}
        </select>
      </div>
      <p role="status" className="mt-1 text-center text-[11px] text-dim">
        {message || (user === null && (
          <>Tersimpan di perangkat ini. <Link href={loginHref(`/komik/${sourceId}:${comicId}`)} className="text-cyan underline">Masuk</Link> untuk sinkron.</>
        ))}
      </p>
    </div>
  );
}

"use client";
import { useEffect, useMemo, useState } from "react";
import { Megaphone, Pencil, Pin, Plus, Trash2 } from "lucide-react";
import {
  ANNOUNCEMENT_EMOJIS,
  type AnnouncementEmoji,
  type AnnouncementReactionRow,
  type CommunityAnnouncement,
} from "@/lib/community";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

interface Props {
  initialAnnouncements?: CommunityAnnouncement[];
  initialReactions?: AnnouncementReactionRow[];
  initialError?: boolean;
}

const PREVIEW_LIMIT = 280;

function formatAnnouncementTime(iso: string): string {
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return "";
  return new Intl.DateTimeFormat("id-ID", {
    day: "numeric",
    month: "short",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    timeZone: "Asia/Jakarta",
  }).format(date);
}

function sortAnnouncements(list: CommunityAnnouncement[]): CommunityAnnouncement[] {
  return [...list].sort((a, b) => {
    if (a.is_pinned !== b.is_pinned) return a.is_pinned ? -1 : 1;
    return Date.parse(b.created_at) - Date.parse(a.created_at);
  });
}

function errorText(err: { message?: string } | null | undefined, fallback: string): string {
  const msg = err?.message ?? "";
  if (msg.includes("akun_diblokir")) return "Akun kamu sedang diblokir.";
  if (msg.includes("harus_login")) return "Silakan masuk untuk memberi reaksi.";
  if (msg.includes("emoji_tidak_sah")) return "Emoji tidak valid.";
  if (msg.includes("bukan_developer") || msg.includes("permission")) {
    return "Hanya Developer yang dapat mengelola pengumuman.";
  }
  return fallback;
}

export function Announcements({
  initialAnnouncements = [],
  initialReactions = [],
  initialError = false,
}: Props) {
  const user = useUser();
  const [items, setItems] = useState<CommunityAnnouncement[]>(() => sortAnnouncements(initialAnnouncements));
  const [reactions, setReactions] = useState<AnnouncementReactionRow[]>(initialReactions);
  const [loading, setLoading] = useState(initialAnnouncements.length === 0 && !initialError);
  const [isDeveloper, setIsDeveloper] = useState(false);
  const [expandedIds, setExpandedIds] = useState<Set<string>>(() => new Set());
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [busyReactionKey, setBusyReactionKey] = useState<string | null>(null);

  // Form state (khusus Developer)
  const [formOpen, setFormOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [title, setTitle] = useState("");
  const [content, setContent] = useState("");
  const [imageUrl, setImageUrl] = useState("");
  const [isPinned, setIsPinned] = useState(false);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    setItems(sortAnnouncements(initialAnnouncements));
    setReactions(initialReactions);
    setLoading(false);
  }, [initialAnnouncements, initialReactions]);

  // Fallback load di client jika SSR belum membawa data.
  useEffect(() => {
    if (initialAnnouncements.length > 0 || initialError) return;
    const client = supabase();
    if (!client) {
      setLoading(false);
      return;
    }
    let active = true;
    Promise.all([
      client
        .from("community_announcements")
        .select("*")
        .order("is_pinned", { ascending: false })
        .order("created_at", { ascending: false }),
      client.from("announcement_reactions").select("announcement_id,user_id,emoji"),
    ])
      .then(([annRes, rxRes]) => {
        if (!active) return;
        if (annRes.error) {
          setStatusMessage("Gagal memuat pengumuman. Periksa koneksi.");
          return;
        }
        setItems(sortAnnouncements((annRes.data ?? []) as CommunityAnnouncement[]));
        setReactions((rxRes.data ?? []) as AnnouncementReactionRow[]);
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [initialAnnouncements.length, initialError]);

  useEffect(() => {
    if (!user) {
      setIsDeveloper(false);
      return;
    }
    const client = supabase();
    if (!client) return;
    let active = true;
    client
      .from("profiles")
      .select("is_developer")
      .eq("id", user.id)
      .maybeSingle()
      .then(({ data }) => {
        if (!active) return;
        setIsDeveloper(Boolean(data?.is_developer));
      });
    return () => {
      active = false;
    };
  }, [user]);

  const reactionSummary = useMemo(() => {
    const map = new Map<string, { counts: Record<string, number>; mine: Set<string> }>();
    for (const row of reactions) {
      let bucket = map.get(row.announcement_id);
      if (!bucket) {
        bucket = { counts: {}, mine: new Set() };
        map.set(row.announcement_id, bucket);
      }
      bucket.counts[row.emoji] = (bucket.counts[row.emoji] ?? 0) + 1;
      if (user && row.user_id === user.id) {
        bucket.mine.add(row.emoji);
      }
    }
    return map;
  }, [reactions, user]);

  function openCreateForm() {
    setEditingId(null);
    setTitle("");
    setContent("");
    setImageUrl("");
    setIsPinned(false);
    setFormOpen(true);
    setStatusMessage(null);
  }

  function openEditForm(item: CommunityAnnouncement) {
    setEditingId(item.id);
    setTitle(item.title);
    setContent(item.content);
    setImageUrl(item.image_url ?? "");
    setIsPinned(item.is_pinned);
    setFormOpen(true);
    setStatusMessage(null);
  }

  async function handleSave(e: React.FormEvent) {
    e.preventDefault();
    const client = supabase();
    if (!client || !user || !isDeveloper) return;

    const cleanTitle = title.trim();
    const cleanContent = content.trim();
    const cleanImage = imageUrl.trim() || null;

    if (!cleanTitle || cleanTitle.length > 120) {
      setStatusMessage("Judul wajib 1 sampai 120 karakter.");
      return;
    }
    if (!cleanContent || cleanContent.length > 4000) {
      setStatusMessage("Isi pengumuman wajib 1 sampai 4000 karakter.");
      return;
    }
    if (cleanImage && !cleanImage.startsWith("https://")) {
      setStatusMessage("URL gambar harus diawali https://.");
      return;
    }

    setSaving(true);
    setStatusMessage(null);
    if (editingId) {
      const { data, error } = await client
        .from("community_announcements")
        .update({
          title: cleanTitle,
          content: cleanContent,
          image_url: cleanImage,
          is_pinned: isPinned,
          updated_at: new Date().toISOString(),
        })
        .eq("id", editingId)
        .select("*")
        .single();
      setSaving(false);
      if (error) {
        setStatusMessage(errorText(error, "Gagal memperbarui pengumuman."));
        return;
      }
      setItems((prev) =>
        sortAnnouncements(prev.map((p) => (p.id === editingId ? (data as CommunityAnnouncement) : p))),
      );
      setFormOpen(false);
      setEditingId(null);
    } else {
      const { data, error } = await client
        .from("community_announcements")
        .insert({
          author_id: user.id,
          title: cleanTitle,
          content: cleanContent,
          image_url: cleanImage,
          is_pinned: isPinned,
        })
        .select("*")
        .single();
      setSaving(false);
      if (error) {
        setStatusMessage(errorText(error, "Gagal membuat pengumuman."));
        return;
      }
      setItems((prev) => sortAnnouncements([data as CommunityAnnouncement, ...prev]));
      setFormOpen(false);
    }
  }

  async function handleTogglePin(item: CommunityAnnouncement) {
    const client = supabase();
    if (!client || !isDeveloper) return;
    setStatusMessage(null);
    const { data, error } = await client
      .from("community_announcements")
      .update({ is_pinned: !item.is_pinned, updated_at: new Date().toISOString() })
      .eq("id", item.id)
      .select("*")
      .single();
    if (error) {
      setStatusMessage(errorText(error, "Gagal mengubah pin."));
      return;
    }
    setItems((prev) =>
      sortAnnouncements(prev.map((p) => (p.id === item.id ? (data as CommunityAnnouncement) : p))),
    );
  }

  async function handleDelete(item: CommunityAnnouncement) {
    const client = supabase();
    if (!client || !isDeveloper) return;
    if (!window.confirm(`Hapus pengumuman "${item.title}"?`)) return;
    setStatusMessage(null);
    const { error } = await client.from("community_announcements").delete().eq("id", item.id);
    if (error) {
      setStatusMessage(errorText(error, "Gagal menghapus pengumuman."));
      return;
    }
    setItems((prev) => prev.filter((p) => p.id !== item.id));
    setReactions((prev) => prev.filter((r) => r.announcement_id !== item.id));
  }

  async function handleToggleReaction(announcementId: string, emoji: AnnouncementEmoji) {
    if (!user) {
      setStatusMessage("Silakan masuk terlebih dahulu untuk memberi reaksi.");
      return;
    }
    const client = supabase();
    if (!client) return;
    const key = `${announcementId}:${emoji}`;
    if (busyReactionKey === key) return;
    setBusyReactionKey(key);
    setStatusMessage(null);

    const { data, error } = await client.rpc("toggle_announcement_reaction", {
      p_announcement_id: announcementId,
      p_emoji: emoji,
    });
    setBusyReactionKey(null);
    if (error) {
      setStatusMessage(errorText(error, "Gagal memperbarui reaksi."));
      return;
    }
    const active = Boolean((data as { active?: boolean } | null)?.active);
    setReactions((prev) => {
      const withoutMine = prev.filter(
        (r) => !(r.announcement_id === announcementId && r.user_id === user.id && r.emoji === emoji),
      );
      if (active) {
        return [...withoutMine, { announcement_id: announcementId, user_id: user.id, emoji }];
      }
      return withoutMine;
    });
  }

  function toggleExpanded(id: string) {
    setExpandedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  }

  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h2 className="flex items-center gap-2 font-head text-lg font-extrabold">
            <Megaphone size={18} className="text-cyan" aria-hidden />
            #pengumuman
          </h2>
          <p className="text-xs text-mute">
            Info dan pembaruan resmi dari Developer. Member dapat memberi reaksi emoji.
          </p>
        </div>
        {isDeveloper && (
          <button
            type="button"
            onClick={openCreateForm}
            className="inline-flex min-h-10 items-center gap-1.5 rounded-xl bg-blue px-3.5 text-sm font-bold text-white transition hover:brightness-110"
          >
            <Plus size={16} aria-hidden />
            Buat Pengumuman
          </button>
        )}
      </div>

      {statusMessage && (
        <p role="alert" className="rounded-xl border border-line bg-card px-3.5 py-2.5 text-sm text-mute">
          {statusMessage}
        </p>
      )}

      {isDeveloper && formOpen && (
        <form onSubmit={handleSave} className="space-y-3 rounded-2xl border border-cyan/40 bg-card p-4">
          <h3 className="font-head text-base font-bold">
            {editingId ? "Edit Pengumuman" : "Pengumuman Baru"}
          </h3>
          <div>
            <label className="mb-1 block text-xs font-semibold text-mute" htmlFor="ann-title">
              Judul
            </label>
            <input
              id="ann-title"
              type="text"
              maxLength={120}
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Judul pengumuman"
              className="min-h-11 w-full rounded-xl border border-line bg-bg px-3 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-mute" htmlFor="ann-content">
              Isi Pengumuman
            </label>
            <textarea
              id="ann-content"
              rows={4}
              maxLength={4000}
              required
              value={content}
              onChange={(e) => setContent(e.target.value)}
              placeholder="Tulis info atau pembaruan untuk komunitas..."
              className="w-full rounded-xl border border-line bg-bg p-3 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-mute" htmlFor="ann-image">
              URL Gambar / Banner (opsional, https://)
            </label>
            <input
              id="ann-image"
              type="url"
              value={imageUrl}
              onChange={(e) => setImageUrl(e.target.value)}
              placeholder="https://..."
              className="min-h-11 w-full rounded-xl border border-line bg-bg px-3 text-sm"
            />
          </div>
          <label className="inline-flex cursor-pointer items-center gap-2 text-sm text-mute">
            <input
              type="checkbox"
              checked={isPinned}
              onChange={(e) => setIsPinned(e.target.checked)}
              className="h-4 w-4 accent-[#2563EB]"
            />
            Sematkan di atas (PINNED)
          </label>
          <div className="flex flex-wrap gap-2 pt-1">
            <button
              type="submit"
              disabled={saving}
              className="min-h-10 rounded-xl bg-blue px-4 text-sm font-bold text-white disabled:opacity-60"
            >
              {saving ? "Menyimpan..." : editingId ? "Simpan Perubahan" : "Publikasikan"}
            </button>
            <button
              type="button"
              onClick={() => setFormOpen(false)}
              className="min-h-10 rounded-xl border border-line px-4 text-sm font-semibold text-mute hover:text-white"
            >
              Batal
            </button>
          </div>
        </form>
      )}

      {loading ? (
        <p role="status" className="py-10 text-center text-sm text-mute">Memuat pengumuman...</p>
      ) : initialError && items.length === 0 ? (
        <p role="alert" className="rounded-2xl border border-line bg-card p-6 text-center text-sm text-mute">
          Gagal memuat pengumuman. Periksa koneksi lalu muat ulang halaman.
        </p>
      ) : items.length === 0 ? (
        <p role="status" className="rounded-2xl border border-line bg-card p-6 text-center text-sm text-mute">
          Belum ada pengumuman dari Developer.
        </p>
      ) : (
        <ul className="space-y-4">
          {items.map((item) => {
            const isLong = item.content.length > PREVIEW_LIMIT;
            const expanded = expandedIds.has(item.id);
            const shownContent =
              isLong && !expanded ? `${item.content.slice(0, PREVIEW_LIMIT).trimEnd()}...` : item.content;
            const summary = reactionSummary.get(item.id);

            return (
              <li
                key={item.id}
                className={`space-y-3 rounded-2xl border bg-card p-4 ${
                  item.is_pinned ? "border-cyan/50" : "border-line"
                }`}
              >
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="min-w-0 flex-1 space-y-1">
                    <div className="flex flex-wrap items-center gap-2">
                      {item.is_pinned && (
                        <span className="inline-flex items-center gap-1 rounded-full bg-blue/25 px-2 py-0.5 text-[10px] font-extrabold uppercase tracking-wide text-cyan">
                          <Pin size={10} aria-hidden />
                          PINNED
                        </span>
                      )}
                      <time className="text-xs text-dim" dateTime={item.created_at}>
                        {formatAnnouncementTime(item.created_at)}
                      </time>
                    </div>
                    <h3 className="font-head text-base font-extrabold leading-snug">{item.title}</h3>
                  </div>

                  {isDeveloper && (
                    <div className="flex shrink-0 items-center gap-1">
                      <button
                        type="button"
                        onClick={() => handleTogglePin(item)}
                        aria-label={item.is_pinned ? "Lepas sematan" : "Sematkan"}
                        title={item.is_pinned ? "Lepas sematan" : "Sematkan"}
                        className="rounded-lg border border-line p-2 text-mute hover:bg-lift hover:text-white"
                      >
                        <Pin size={14} aria-hidden />
                      </button>
                      <button
                        type="button"
                        onClick={() => openEditForm(item)}
                        aria-label="Edit pengumuman"
                        title="Edit pengumuman"
                        className="rounded-lg border border-line p-2 text-mute hover:bg-lift hover:text-white"
                      >
                        <Pencil size={14} aria-hidden />
                      </button>
                      <button
                        type="button"
                        onClick={() => handleDelete(item)}
                        aria-label="Hapus pengumuman"
                        title="Hapus pengumuman"
                        className="rounded-lg border border-line p-2 text-mute hover:bg-lift hover:text-red-400"
                      >
                        <Trash2 size={14} aria-hidden />
                      </button>
                    </div>
                  )}
                </div>

                {item.image_url && item.image_url.startsWith("https://") && (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img
                    src={item.image_url}
                    alt={item.title}
                    referrerPolicy="no-referrer"
                    className="max-h-72 w-full rounded-xl border border-line bg-lift object-cover"
                  />
                )}

                <div className="space-y-1.5">
                  <p className="whitespace-pre-wrap break-words text-sm leading-relaxed text-mute">
                    {shownContent}
                  </p>
                  {isLong && (
                    <button
                      type="button"
                      onClick={() => toggleExpanded(item.id)}
                      className="text-xs font-bold text-cyan hover:underline"
                    >
                      {expanded ? "Tutup" : "Selengkapnya"}
                    </button>
                  )}
                </div>

                <div className="flex flex-wrap gap-1.5 pt-1">
                  {ANNOUNCEMENT_EMOJIS.map((emoji) => {
                    const count = summary?.counts[emoji] ?? 0;
                    const active = summary?.mine.has(emoji) ?? false;
                    return (
                      <button
                        key={emoji}
                        type="button"
                        onClick={() => handleToggleReaction(item.id, emoji)}
                        disabled={busyReactionKey === `${item.id}:${emoji}`}
                        aria-pressed={active}
                        className={`inline-flex min-h-8 items-center gap-1 rounded-full border px-2.5 text-xs font-semibold transition ${
                          active
                            ? "border-cyan bg-blue/25 text-white"
                            : "border-line bg-lift/60 text-mute hover:border-cyan/40 hover:text-white"
                        } disabled:opacity-60`}
                      >
                        <span aria-hidden>{emoji}</span>
                        {count > 0 && <span>{count}</span>}
                      </button>
                    );
                  })}
                </div>
              </li>
            );
          })}
        </ul>
      )}
    </section>
  );
}

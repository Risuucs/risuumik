"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import { ArrowDown } from "lucide-react";
import { ChatSkeleton } from "@/components/Skeletons";
import { Composer, MESSAGE_COLUMNS, MessageList, type Message, type ReplyTarget } from "./Messages";
import { Guest } from "@/components/auth/Guest";
import { BanHint, BannedDialog } from "@/components/BanNotice";
import { CHAT_SLOW_MODE_SECONDS } from "@/lib/community";
import { adminDelete, useBan, useDeveloper } from "@/lib/moderation";
import { supabase } from "@/lib/supabase/client";
import { useUser } from "@/lib/useUser";

const limits: [string, string][] = [
  ["slow_mode_active", `Slow mode aktif. Tunggu ${CHAT_SLOW_MODE_SECONDS} detik sebelum mengirim lagi.`],
  ["chat_terlalu_cepat", "Tunggu 3 detik sebelum mengirim lagi."],
  ["chat_batas_menit", "Terlalu banyak pesan. Tunggu sebentar."],
];

interface PresenceEntry {
  user_id?: string;
  username?: string;
  typing?: boolean;
}

/** Obrolan global, tabel yang sama dengan aplikasi. Hanya untuk yang sudah masuk. */
export function Chat() {
  const user = useUser();
  const [items, setItems] = useState<Message[] | null>(null);
  const [failed, setFailed] = useState(false);
  const [replyTarget, setReplyTarget] = useState<ReplyTarget | null>(null);
  const [cooldownUntil, setCooldownUntil] = useState(0);
  const [cooldownSeconds, setCooldownSeconds] = useState(0);
  const [typingUsers, setTypingUsers] = useState<string[]>([]);
  const [unreadCount, setUnreadCount] = useState(0);

  const developer = useDeveloper(user?.id);
  const { ban, alert, blocked, close } = useBan(user?.id);

  const listRef = useRef<HTMLDivElement>(null);
  const nearBottomRef = useRef(true);
  const prevIdsRef = useRef<Set<string> | null>(null);
  const presenceRef = useRef<ReturnType<NonNullable<ReturnType<typeof supabase>>["channel"]> | null>(null);
  const myNameRef = useRef("Pembaca");
  const lastTypingSentRef = useRef(0);
  const stopTypingTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const drop = (id: unknown) => setItems((old) => old?.filter((m) => m.id !== id) ?? null);

  const scrollToBottom = useCallback((smooth = true) => {
    const el = listRef.current;
    if (!el) return;
    el.scrollTo({ top: el.scrollHeight, behavior: smooth ? "smooth" : "auto" });
    nearBottomRef.current = true;
    setUnreadCount(0);
  }, []);

  const reload = useCallback(async () => {
    const res = await supabase()
      ?.from("global_messages")
      .select(MESSAGE_COLUMNS)
      .order("created_at", { ascending: false })
      .limit(50);
    if (!res) return;
    setFailed(!!res.error);
    if (res.data) {
      const next = res.data as unknown as Message[];
      setItems(next);
    }
  }, []);

  // Ambil nama tampilan sendiri untuk typing indicator.
  useEffect(() => {
    const sb = supabase();
    if (!user || !sb) return;
    sb.from("profiles")
      .select("username")
      .eq("id", user.id)
      .maybeSingle()
      .then(({ data }) => {
        if (data?.username) myNameRef.current = data.username;
      });
  }, [user]);

  // Countdown slow mode 10 detik.
  useEffect(() => {
    if (cooldownUntil <= Date.now()) {
      setCooldownSeconds(0);
      return;
    }
    const tick = () => {
      const remaining = Math.max(0, Math.ceil((cooldownUntil - Date.now()) / 1000));
      setCooldownSeconds(remaining);
    };
    tick();
    const id = setInterval(tick, 500);
    return () => clearInterval(id);
  }, [cooldownUntil]);

  // Langganan pesan realtime.
  useEffect(() => {
    const sb = supabase();
    if (!user || !sb) return;
    reload();
    const channel = sb
      .channel("web:global_messages")
      .on("postgres_changes", { event: "*", schema: "public", table: "global_messages" }, (change) => {
        // Pesan yang dihapus langsung hilang, tanpa menunggu muat ulang.
        if (change.eventType === "DELETE") drop(change.old.id);
        reload();
      })
      .subscribe();
    return () => {
      sb.removeChannel(channel);
    };
  }, [user, reload]);

  // Typing indicator via Supabase Realtime Presence (in-memory, tanpa DB).
  useEffect(() => {
    const sb = supabase();
    if (!user || !sb) return;
    const channel = sb.channel("global_chat_presence", {
      config: { presence: { key: user.id } },
    });
    presenceRef.current = channel;
    channel
      .on("presence", { event: "sync" }, () => {
        const state = channel.presenceState() as Record<string, PresenceEntry[]>;
        const names = new Set<string>();
        for (const [key, list] of Object.entries(state)) {
          if (key === user.id) continue;
          if (list.some((p) => p.typing)) {
            const label = list.find((p) => p.username)?.username ?? "Seseorang";
            names.add(label);
          }
        }
        setTypingUsers([...names]);
      })
      .subscribe();
    return () => {
      if (stopTypingTimerRef.current) clearTimeout(stopTypingTimerRef.current);
      presenceRef.current = null;
      sb.removeChannel(channel);
    };
  }, [user]);

  // Kelola auto-scroll vs tombol "Lompat ke terbaru".
  useEffect(() => {
    if (!items) return;
    const currentIds = new Set(items.map((m) => m.id));
    if (prevIdsRef.current === null) {
      prevIdsRef.current = currentIds;
      requestAnimationFrame(() => scrollToBottom(false));
      return;
    }
    let addedOthers = 0;
    for (const m of items) {
      if (!prevIdsRef.current.has(m.id) && m.user_id !== user?.id) {
        addedOthers++;
      }
    }
    prevIdsRef.current = currentIds;
    if (nearBottomRef.current) {
      requestAnimationFrame(() => scrollToBottom(true));
    } else if (addedOthers > 0) {
      setUnreadCount((c) => c + addedOthers);
    }
  }, [items, scrollToBottom, user?.id]);

  function handleScroll() {
    const el = listRef.current;
    if (!el) return;
    const nearBottom = el.scrollHeight - el.scrollTop - el.clientHeight < 120;
    nearBottomRef.current = nearBottom;
    if (nearBottom && unreadCount > 0) setUnreadCount(0);
  }

  function clearTyping() {
    if (stopTypingTimerRef.current) {
      clearTimeout(stopTypingTimerRef.current);
      stopTypingTimerRef.current = null;
    }
    const ch = presenceRef.current;
    if (ch && user) {
      void ch.track({ user_id: user.id, username: myNameRef.current, typing: false });
    }
  }

  function handleTyping() {
    const ch = presenceRef.current;
    if (!ch || !user) return;
    const now = Date.now();
    if (now - lastTypingSentRef.current >= 3000) {
      lastTypingSentRef.current = now;
      void ch.track({ user_id: user.id, username: myNameRef.current, typing: true });
    }
    if (stopTypingTimerRef.current) clearTimeout(stopTypingTimerRef.current);
    stopTypingTimerRef.current = setTimeout(clearTyping, 4000);
  }

  if (user === undefined) return <section className="panel mx-auto max-w-xl"><ChatSkeleton /></section>;
  if (!user) {
    return (
      <Guest
        title="Masuk untuk ikut obrolan"
        text="Obrolan hanya bisa dibaca pengguna yang sudah masuk."
        next="/komunitas?tab=obrolan"
      />
    );
  }

  async function send(content: string) {
    clearTyping();
    const payload: { user_id: string; content: string; reply_to_id?: string | null } = {
      user_id: user!.id,
      content,
    };
    if (replyTarget) payload.reply_to_id = replyTarget.id;

    const res = await supabase()!.from("global_messages").insert(payload);
    if (res.error) {
      // Pesan status tidak kosong agar Composer mengembalikan teks yang diketik.
      if (await blocked(res.error)) return "Pesan tidak terkirim.";
      if (res.error.message.includes("slow_mode_active") && !developer) {
        setCooldownUntil(Date.now() + CHAT_SLOW_MODE_SECONDS * 1000);
      }
      return limits.find(([code]) => res.error.message.includes(code))?.[1] ?? "Pesan gagal dikirim.";
    }
    setReplyTarget(null);
    if (!developer) {
      setCooldownUntil(Date.now() + CHAT_SLOW_MODE_SECONDS * 1000);
    }
    await reload();
    requestAnimationFrame(() => scrollToBottom(true));
    return "";
  }

  async function remove(m: Message) {
    if (m.user_id === user!.id) await supabase()!.from("global_messages").delete().eq("id", m.id);
    else if (await adminDelete("message", m.id)) drop(m.id);
    else return;
    reload();
  }

  function startReply(m: Message) {
    setReplyTarget({
      id: m.id,
      username: m.profiles?.username ?? "Pembaca",
      snippet: m.content.slice(0, 100),
    });
  }

  const typingText =
    typingUsers.length === 0
      ? null
      : typingUsers.length === 1
        ? `${typingUsers[0]} sedang mengetik...`
        : typingUsers.length === 2
          ? `${typingUsers[0]} dan ${typingUsers[1]} sedang mengetik...`
          : `${typingUsers[0]} dan ${typingUsers.length - 1} lainnya sedang mengetik...`;

  return (
    <section className="panel mx-auto max-w-xl">
      <div className="relative">
        <div
          ref={listRef}
          onScroll={handleScroll}
          className="max-h-[55dvh] overflow-y-auto pr-1"
        >
          {failed ? (
            <p className="text-sm text-mute">Obrolan gagal dimuat.</p>
          ) : !items ? (
            <ChatSkeleton />
          ) : !items.length ? (
            <p className="text-sm text-mute">Belum ada pesan.</p>
          ) : (
            <MessageList
              items={[...items].reverse()}
              me={user.id}
              moderator={developer}
              onDelete={remove}
              onReply={startReply}
            />
          )}
        </div>

        {unreadCount > 0 && (
          <button
            type="button"
            onClick={() => scrollToBottom(true)}
            className="absolute bottom-3 left-1/2 inline-flex -translate-x-1/2 items-center gap-1.5 rounded-full border border-cyan/50 bg-blue px-3.5 py-1.5 text-xs font-bold text-white shadow-lg transition hover:brightness-110"
          >
            <span>{unreadCount} pesan baru</span>
            <ArrowDown size={13} aria-hidden />
            <span>Lompat ke terbaru</span>
          </button>
        )}
      </div>

      {typingText && (
        <p className="mt-2 px-1 text-xs italic text-cyan">{typingText}</p>
      )}

      <BanHint ban={ban} />
      <Composer
        max={500}
        placeholder="Tulis pesan..."
        onSend={send}
        cooldownSeconds={cooldownSeconds}
        replyTarget={replyTarget}
        onCancelReply={() => setReplyTarget(null)}
        onTyping={handleTyping}
      />
      {alert && <BannedDialog ban={alert} onClose={close} />}
    </section>
  );
}

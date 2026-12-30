# ARCHITECTURE — Upgrade Komunitas, Info, Chat Umum & Leaderboard Top EXP (RisuuMik)

> Disarankan ditaruh di repo sebagai `docs/komunitas/ARCHITECTURE.md` agar tidak menimpa `ARCHITECTURE.md` root (integrasi sumber Kiryuu & Shinigami).

## 1. Gambaran Umum Arsitektur

```
Web (Next.js App Router)          Mobile (Flutter Android)
├── /komunitas (2-kolom desktop)  ├── CommunityScreen (Tabs)
│   ├── #pengumuman (Info)        │   ├── AnnouncementsTab
│   ├── #chat-umum (Realtime)     │   ├── ChatScreen
│   ├── Leaderboard (Top EXP)     │   └── LeaderboardTab
│   ├── Ulasan (existing)         │
│   └── Cari Member (existing)    │
└──────────────┬──────────────────┴──────────────┬───────────┘
               ▼                                 ▼
         Supabase (Postgres + RLS + Realtime + RPC)
         ├── public.community_announcements (baru)
         ├── public.announcement_reactions (baru)
         ├── public.global_messages (+ reply_to_id, is_pinned)
         ├── public.profiles (read-only untuk leaderboard)
         ├── RPC: get_exp_leaderboard, get_my_leaderboard_rank
         ├── RPC: toggle_announcement_reaction
         ├── Trigger: slow mode 10s di global_messages
         └── Realtime: postgres_changes + Presence (typing)
```

## 2. Desain Skema Database (`0018_komunitas_v2.sql`)

### 2.1 Alter `public.global_messages`

```sql
alter table public.global_messages
  add column if not exists reply_to_id uuid references public.global_messages(id) on delete set null,
  add column if not exists is_pinned boolean not null default false;

create index if not exists global_messages_reply_to
  on public.global_messages (reply_to_id) where reply_to_id is not null;
```

### 2.2 Trigger Slow Mode Server-Side (10 detik)

* Diterapkan `before insert on public.global_messages`:
  * Jika pengirim memiliki `is_developer = true`, lewati slow mode.
  * Selain itu, cek `created_at` pesan terakhir milik `new.user_id` di `public.global_messages`.
  * Jika `now() - last_created_at < interval '10 seconds'`, raise exception `'slow_mode_active'` dengan `errcode = 'P0001'`.
* Alasan: lebih akurat dan tidak memerlukan `service_role` seperti `public.check_rate_limit`, tetap bisa dipakai langsung dari insert authenticated.

### 2.3 Tabel `public.community_announcements`

```sql
create table public.community_announcements (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 120),
  content text not null check (length(btrim(content)) between 1 and 4000),
  image_url text check (image_url is null or image_url ~ '^https://'),
  is_pinned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index community_announcements_feed
  on public.community_announcements (is_pinned desc, created_at desc);
```

* **RLS:**
  * `select`: `anon, authenticated` (`using (true)`).
  * `insert / update / delete`: **hanya Developer** via `(select exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.is_developer))`.
* Tambahkan ke `supabase_realtime` bila ingin feed live (opsional, karena Info jarang berubah).

### 2.4 Tabel `public.announcement_reactions`

```sql
create table public.announcement_reactions (
  announcement_id uuid not null references public.community_announcements(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  emoji text not null check (emoji in ('👍', '❤️', '🔥', '😂', '😮', '🎉')),
  created_at timestamptz not null default now(),
  primary key (announcement_id, user_id, emoji)
);
create index announcement_reactions_ann on public.announcement_reactions (announcement_id);
```

* **RLS:**
  * `select`: `anon, authenticated` (`using (true)`).
  * `insert / delete`: melalui RPC `public.toggle_announcement_reaction(p_announcement_id uuid, p_emoji text)` (cek `auth.uid()`, cek `not private.is_banned(auth.uid())`, validasi whitelist emoji, lalu toggle insert/delete dan kembalikan state baru `{ active: boolean, count: int }`).

### 2.5 RPC Leaderboard Top EXP

1. **`public.get_exp_leaderboard(p_limit int default 15, p_offset int default 0, p_include_dev boolean default false)`**
   * Clamp `p_limit` antara `1..50`, `p_offset >= 0`.
   * Menghitung peringkat menggunakan `row_number() over (order by p.exp desc, p.created_at asc, p.id asc)`.
   * Jika `p_include_dev = false`, filter `where not p.is_developer`.
   * Mengembalikan: `rank bigint`, `user_id uuid`, `username text`, `handle text`, `tag_code text`, `avatar_url text`, `level int`, `exp int`, `is_developer boolean`.
   * `grant execute` ke `anon, authenticated`.
2. **`public.get_my_leaderboard_rank(p_include_dev boolean default false)`**
   * Mengembalikan baris tunggal posisi user saat ini (`auth.uid()`). Jika guest (`auth.uid() is null`), kembalikan 0 baris.
   * `grant execute` ke `authenticated`.

*(Gunakan index pada `public.profiles (exp desc, created_at asc)` agar query ranking tetap cepat meski jumlah member membesar.)*

## 3. Arsitektur Frontend (Web & Mobile)

### 3.1 Routing & Layout `/komunitas` (Web)

* Tetap gunakan query param `?tab=` agar bookmark/deep link lama tetap jalan:
  * `info` (channel `#pengumuman`)
  * `obrolan` (channel `#chat-umum`)
  * `leaderboard` (podium Top 3 + list + sticky bar `KAMU`)
  * `ulasan` (existing)
  * `member` (existing)
* Komponen `CommunityShell.tsx`:
  * **Desktop (`md:` ke atas):** Grid `220px 1fr` (sidebar kiri sticky dengan grup `UTAMA`, `INFO`, `UMUM`, `LAINNYA`).
  * **Mobile (`< md`):** Horizontal segment tabs yang sudah dipakai sebelumnya.

### 3.2 Alur Reply, Slow Mode & Typing Indicator di Chat Umum

* **Reply:**
  * Client menyimpan state `replyTarget: { id, username, snippet } | null`.
  * Saat mengirim, payload insert menyertakan `reply_to_id: replyTarget?.id ?? null`.
  * Saat render daftar pesan, map `messagesById` untuk menampilkan preview pesan asal; jika id tidak ada di batch yang ter-load, ambil fallback singkat atau tampilkan `"Pesan sebelumnya"`.
* **Slow mode (10 detik):**
  * Client menyimpan `cooldownUntil` (di state dari `lastSentAt + 10_000`) untuk menampilkan countdown `Tunggu Xs` pada tombol Kirim.
  * Server trigger menjadi pertahanan utama; jika server mengembalikan error `slow_mode_active`, UI menampilkan pesan toast ramah.
* **Typing Indicator (Realtime Presence):**
  * Gunakan channel Supabase terpisah atau channel yang sama: `supabase.channel('global_chat_presence')`.
  * Throttle pengiriman event `track({ user_id, username, typing: true })` (kirim ulang maksimal tiap 3 detik saat mengetik; `untrack` / `typing: false` setelah 4 detik idle atau saat submit).
  * Jangan pernah menyimpan status mengetik ke Postgres.
* **Tombol `"Lompat ke terbaru"`:**
  * Deteksi posisi scroll container: `isNearBottom = scrollHeight - scrollTop - clientHeight < 120`.
  * Jika pesan baru masuk saat `isNearBottom === true`, auto-scroll ke bawah.
  * Jika `isNearBottom === false`, pertahankan posisi baca user, tambah counter `unreadCount`, dan tampilkan tombol mengambang `"N pesan baru ↓ Lompat ke terbaru"`.

### 3.3 Podium Top 3 Leaderboard

* Pisahkan `items.slice(0, 3)` untuk podium (`[rank2, rank1, rank3]` secara visual di layar) dan `items.slice(3)` untuk daftar tabel/baris.
* Baris sticky posisi `KAMU` selalu ditempel di `sticky bottom-16 md:bottom-4` (beri jarak aman agar tidak tertutup floating dock web).

## 4. Rencana Verifikasi & Uji Coba

| Area | Pengujian Minimal |
| :--- | :--- |
| SQL (`0018_komunitas_v2.test.sql`) | Non-dev ditolak insert announcement; dev lolos; toggle reaksi idempoten; banned user ditolak reaksi & chat; 2 chat < 10 detik ditolak trigger; leaderboard exclude dev bekerja & `get_my_leaderboard_rank` akurat. |
| Web (`web/`) | `npm run build` sukses; cek desktop & mobile pada `?tab=info`, `?tab=obrolan`, `?tab=leaderboard`, `?tab=ulasan`, `?tab=member`; pastikan `/tentang` bersih dari kata `pet`. |
| Mobile (`mobile/`) | `flutter analyze` & `flutter test` hijau (lokal atau GitHub Actions `android-debug.yml`); cek manual di Android untuk Reply, Slow Mode, Podium Leaderboard, dan Info. |
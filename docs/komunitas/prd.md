# PRD — Upgrade Komunitas, Info, Chat Umum & Leaderboard Top EXP (RisuuMik)

> Disarankan ditaruh di repo sebagai `docs/komunitas/PRD.md` agar tidak menimpa `PRD.md` root (integrasi sumber Kiryuu & Shinigami).

## 1. Latar Belakang & Tujuan

Berdasarkan audit langsung `risuumik.my.id` dan referensi UX komunitas gaya Discord pada Shinigami (tanpa iklan):

* Halaman `/komunitas` saat ini hanya berupa 3 tab datar (`Ulasan`, `Obrolan`, `Cari Member`).
* `Obrolan` (`public.global_messages`) belum mendukung *reply/quote*, *slow mode*, *typing indicator*, maupun tombol `"Lompat ke terbaru"`.
* Belum ada channel **Info / Pengumuman** terstruktur (khusus Developer yang menulis, member baca + reaksi emoji).
* Belum ada **Leaderboard Top EXP** untuk memaksimalkan sistem Level (`1–1000`), Gelar (`Rakyat–Emperor`), dan EXP yang sudah aktif.
* Halaman `/tentang` masih memuat sisa teks fitur **Pet** yang sudah dihapus (`baris 48 & 68`).

**Tujuan utama:**

1. Merombak `/komunitas` (web desktop 2 kolom ala Discord; mobile tab/drawer ringkas) dengan fokus ramping: **Info**, **Chat Umum**, **Leaderboard Top EXP** (sambil mempertahankan **Ulasan** dan **Cari Member** yang sudah ada).
2. Menambah retensi dan interaksi komunitas tanpa iklan dan tanpa memicu spam.
3. Menjaga paritas fitur antara `web/` (Next.js) dan `mobile/` (Flutter Android).

## 2. Ruang Lingkup Fitur (In-Scope)

### F1. Bersih-bersih Teks Pet di `/tentang`

* Hapus penyebutan "pet" pada `web/src/app/tentang/page.tsx` baris 48 dan 68.
* Tidak menghapus tabel DB lama `pet_name` di `profiles` agar tidak merusak migrasi/klien lama.

### F2. Channel Info / Pengumuman (`#pengumuman`)

* **Hak akses:** Semua pengguna terautentikasi dan tamu (guest) dapat **membaca** pengumuman; hanya akun **`is_developer = true`** yang dapat membuat, mengedit, menyematkan (`is_pinned`), atau menghapus pengumuman.
* **Konten:** Judul, isi teks (mendukung teks panjang dengan toggle *Selengkapnya*), URL gambar/banner opsional (https only), timestamp, dan badge `PINNED`.
* **Interaksi member:** Reaksi emoji terbatas (preset aman: `👍`, `❤️`, `🔥`, `😂`, `😮`, `🎉`) dengan toggle 1 kali per `(announcement_id, user_id, emoji)`. Member tidak bisa mengirim pesan teks di channel Info.

### F3. Leaderboard Top EXP

* **Podium Top 3:** Peringkat 1 di tengah (paling tinggi, aksen emas), Peringkat 2 di kiri (perak), Peringkat 3 di kanan (perunggu). Menampilkan avatar, `username` (nama), `@handle #tag_code`, badge gelar, `level`, dan total `exp`.
* **Daftar Peringkat 4+:** Baris rapi dengan pagination (`Muat 12 lagi` atau `limit/offset`).
* **Sticky Bar Posisi Saya (`KAMU`):** Selalu terlihat di bawah layar untuk user yang sedang login, menampilkan peringkat, level, dan total EXP miliknya tanpa harus scroll.
* **Aturan Fairness:** Parameter `p_include_dev boolean default false` pada RPC (default akun `is_developer = true` tidak memakan podium Top 3 member; bisa diubah nanti bila pemilik repo menghendaki).
* **Tab Periode (opsional tahap lanjutan):** Tahap ini cukup **Sepanjang Masa** (`profiles.exp`). *Musim/Mingguan* masuk Non-Goals agar skema tetap ringan.

### F4. Upgrade Chat Umum (`#chat-umum`)

* **Reply / Quote pesan:** User dapat membalas pesan tertentu (`reply_to_id`). Pesan balasan menampilkan kotak kecil nama pengirim + cuplikan 1 baris pesan yang dibalas. Jika pesan asal dihapus, tampil `"Pesan telah dihapus"`.
* **Slow mode (10 detik):** Mencegah spam di sisi UI (hitung mundur tombol kirim) **dan** ditegakkan di sisi server/DB melalui trigger atau RPC dengan `private.rate_limits` / pengecekan waktu pesan terakhir user.
* **Typing indicator:** Menggunakan Supabase Realtime Presence (`broadcast/presence` di memory, **tanpa** menulis ke database).
* **Tombol `"Lompat ke terbaru"`:** Saat user sedang scroll ke atas dan pesan baru masuk, jangan paksa auto-scroll—tampilkan tombol mengambang dengan jumlah pesan baru.
* **Pertahankan moderasi yang ada:** Akun terkena ban (`private.is_banned`) tetap tidak bisa kirim pesan/reaksi; Developer tetap bisa menghapus pesan lewat tombol moderasi/admin.

### F5. Layout Komunitas 2 Kolom (Web) & Paritas Mobile

* **Web desktop (`>= md`):** Sidebar kiri berisi grup:
  * Utama: `Leaderboard`
  * **INFO:** `#pengumuman`
  * **UMUM:** `#chat-umum`
  * **LAINNYA:** `Ulasan`, `Cari Member`
* **Web mobile (`< md`):** Horizontal scrollable tabs/pills dengan URL query tetap kompatibel (`/komunitas?tab=info|obrolan|leaderboard|ulasan|member`).
* **APK Flutter (`mobile/`):** Tab/menu setara di `mobile/lib/features/community/community_screen.dart`.

## 3. Non-Goals (Di Luar Cakupan)

* Tidak menambahkan iklan, banner judol, sistem *Premium* berbayar, atau *gacha*.
* Tidak menambahkan forum *multi-thread* kompleks (Tanya, Teori, Fanart, Polling, Off-topic) — cukup **Info**, **Chat Umum**, dan **Leaderboard**.
* Tidak menambahkan *upload gambar bebas* ke Chat Umum pada iterasi ini (menghindari beban Storage & moderasi konten).
* Tidak menambahkan leaderboard *Musim/Season* berbasis tabel snapshot baru.
* Tidak mengubah alur login, `extensions/`, atau adapter sumber komik (`Kiryuu`, `Shinigami`, `MangaDex`).

## 4. Kriteria Selesai (Acceptance Criteria)

1. Migrasi `0018_komunitas_v2.sql` berjalan bersih di atas `0001`–`0017` dan lulus uji SQL di `supabase/tests/`.
2. Akun non-developer **ditolak** saat mencoba insert/update/delete `community_announcements`.
3. Akun banned **ditolak** saat mengirim pesan chat atau toggle reaksi pengumuman.
4. Pengiriman 2 pesan chat dalam `< 10 detik` oleh user non-developer ditolak di UI maupun DB.
5. `Leaderboard` menampilkan Podium Top 3, daftar Rank 4+ dengan pagination, dan sticky bar posisi `KAMU`.
6. Teks `"pet"` sudah bersih dari `web/src/app/tentang/page.tsx`.
7. `web/` lolos `npm run build` (TypeScript + Next.js), dan `mobile/` tidak ada error sintaks/tipe (`flutter analyze` / `flutter test` via lokal atau CI).

## 5. Roadmap Eksekusi (4 Tahap)

| Tahap | Nama | Fokus Utama | Target |
| :--- | :--- | :--- | :--- |
| **K1** | Skema DB & Cleanup | `supabase/migrations/0018_komunitas_v2.sql`, tes SQL, hapus teks Pet di `/tentang` | Supabase + 1 file web |
| **K2** | Leaderboard Top EXP | RPC + UI Podium Top 3, list Rank 4+, sticky bar `KAMU` | `web/` lalu `mobile/` |
| **K3** | Channel Info & Layout 2 Kolom | Sidebar Komunitas desktop, feed `#pengumuman`, form Developer, reaksi emoji | `web/` lalu `mobile/` |
| **K4** | Upgrade Chat Umum | Reply/quote, slow mode 10 detik, typing indicator, tombol lompat ke terbaru | `web/` lalu `mobile/` |

Kerjakan **1 tahap per sesi** agar diff kecil, mudah direview, dan tidak merusak fitur yang sudah jalan.
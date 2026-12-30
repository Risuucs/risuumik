# AGENTS.md — Panduan Kerja Agen AI untuk Upgrade Komunitas RisuuMik

> Disarankan ditaruh di repo sebagai `docs/komunitas/AGENTS.md` agar tidak menimpa `AGENTS.md` root (integrasi sumber Kiryuu & Shinigami).

## 1. Aturan Git & Atribusi (WAJIB)

* **DILARANG** menjalankan: `git add`, `git commit`, `git push`, membuat branch/tag/PR, atau mengubah `git config`.
* **DILARANG** menambahkan trailer `Co-Authored-By` atau atribusi AI apa pun pada file/komentar/kode.
* Hanya perintah **read-only** (`git status`, `git diff`, `git log`) yang diperbolehkan. Pemilik repo meninjau dan commit secara manual.

## 2. Aturan Ruang Lingkup (Anti-Ngelantur)

* Kerjakan **HANYA** satu tahap (`K1`, `K2`, `K3`, atau `K4`) sesuai yang diminta di prompt sesi ini.
* **Jangan** menyentuh:
  * `extensions/`, `mobile/lib/sources/`, `web/src/lib/sources/` (adapter komik)
  * `supabase/migrations/0001`–`0017` (migrasi lama yang sudah jalan di produksi — selalu buat file migrasi baru `0018_...sql`)
  * Alur auth, sistem EXP lama, atau panel moderasi yang sudah jalan kecuali dipanggil langsung.
* **Jangan** menambahkan fitur di luar `PRD.md` (no forum multi-thread, no upload gambar di chat, no season snapshot, no iklan/premium).
* **Jangan** menghapus kolom `pet_name` dari `public.profiles` (cukup hapus teks Pet di UI `/tentang`).

## 3. Peta File Resmi (Wajib Diikuti)

### Tahap K1 — Database & Cleanup

* Tambah: `supabase/migrations/0018_komunitas_v2.sql`
* Tambah: `supabase/tests/0018_komunitas_v2.test.sql` (mengikuti pola tes di `supabase/tests/`)
* Edit: `web/src/app/tentang/page.tsx` (hanya hapus sisa teks Pet di baris \~48 dan \~68)

### Tahap K2 — Leaderboard Top EXP

* Web:
  * `web/src/lib/community.ts` (helper/type RPC leaderboard, pengumuman, reaksi — gunakan bersama K2–K4)
  * `web/src/components/community/Leaderboard.tsx`
  * `web/src/app/(app)/komunitas/page.tsx` (tambahkan tab `leaderboard`)
* Mobile:
  * `mobile/lib/features/community/leaderboard_tab.dart`
  * `mobile/lib/features/community/community_screen.dart`

### Tahap K3 — Channel Info & Layout 2 Kolom

* Web:
  * `web/src/components/community/CommunityShell.tsx` (sidebar desktop 2 kolom + tabs mobile)
  * `web/src/components/community/Announcements.tsx` (feed + pin + toggle reaksi + form buat/edit/hapus khusus Developer)
  * `web/src/app/(app)/komunitas/page.tsx`
* Mobile:
  * `mobile/lib/features/community/announcements_tab.dart`
  * `mobile/lib/features/community/community_screen.dart`

### Tahap K4 — Upgrade Chat Umum

* Web:
  * `web/src/components/community/Chat.tsx`
  * `web/src/components/community/Messages.tsx`
* Mobile:
  * `mobile/lib/features/chat/chat_message.dart`
  * `mobile/lib/features/chat/chat_repository.dart`
  * `mobile/lib/features/chat/supabase_chat_repository.dart`
  * `mobile/lib/features/chat/chat_controller.dart`
  * `mobile/lib/features/chat/chat_screen.dart`
  * `mobile/lib/features/chat/chat_messages.dart`

## 4. Konvensi Database & Keamanan Supabase

* Selalu gunakan `security definer` + `set search_path = ''` pada RPC baru.
* Gunakan helper existing dari `0015_admin_moderasi.sql`:
  * `private.require_developer()` untuk aksi khusus Developer (buat/edit/pin/hapus pengumuman).
  * `private.is_banned(auth.uid())` / trigger `private.check_not_banned()` untuk mencegah akun banned mengirim chat/reaksi.
* Nama kolom `public.profiles` yang benar (cek `0016_profil_id_urut.sql`):
  * `id` (uuid)
  * `username` (nama tampilan, boleh spasi)
  * `handle` (`@handle`, huruf kecil 3–24 karakter)
  * `tag_code` (`#nomor` urut)
  * `avatar_url`, `exp`, `level`, `is_developer`, `created_at`
* Jangan lupa `revoke all` lalu `grant` eksplisit ke `anon`/`authenticated`/`service_role`.
* Jangan hardcode secret atau URL project di kode.

## 5. Konvensi Flutter & Web

* **Web (Next.js App Router):**
  * Gunakan komponen dan token warna Tailwind yang sudah ada (`bg-...`, `text-mute`, `font-head`, aksen biru konsisten dengan tema gelap RisuuMik).
  * Pastikan tidak memicu hydration mismatch (untuk timestamp relatif / posisi scroll).
* **Mobile (Flutter/Dart):**
  * Hasil `.clamp(...)` bertipe `num` → selalu tambahkan `.toInt()` bila masuk parameter `int`.
  * Jangan memakai `const` pada konstruktor non-const (`const_with_non_const`).
  * Cek seluruh unused import sebelum selesai agar lolos `flutter analyze`.
  * Tidak perlu menambah package baru di `pubspec.yaml` untuk K1–K4 (semua cukup pakai `supabase_flutter` + widget Flutter standar).
  * Pada widget test: `await tester.pump()` setelah `enterText()`, gunakan `tester.ensureVisible(...)` sebelum tap di `ListView`.

## 6. Verifikasi & Format Laporan Akhir

* **Web:** Jalankan `npm run build` di folder `web/` jika Node/dependensi tersedia.
* **Mobile:** Jika Flutter SDK tersedia, jalankan `flutter analyze` & `flutter test` di `mobile/`. Jika **tidak tersedia** (Windows tanpa SDK lokal), nyatakan jujur di baris pertama bahwa verifikasi dilakukan lewat GitHub Actions `android-debug.yml`.
* **SQL:** Nyatakan apakah migrasi hanya diuji statis atau sudah dijalankan di Supabase lokal/staging.
* Tutup respons dengan ringkasan padat:
  1. Daftar file ditambah/diubah.
  2. Status verifikasi jujur.
  3. Checklist tes manual singkat untuk pemilik repo.
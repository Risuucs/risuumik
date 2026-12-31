# AGENTS.md — Panduan Kerja Agen AI untuk Beranda Spotlight & Ranking (RisuuMik)

> Disarankan ditaruh di repo sebagai `docs/beranda/AGENTS.md` agar tidak menimpa `AGENTS.md` root maupun `docs/komunitas/AGENTS.md`.

## 1. Aturan Git & Atribusi (WAJIB)

* **DILARANG** menjalankan: `git add`, `git commit`, `git push`, membuat branch/tag/PR, atau mengubah `git config`.
* **DILARANG** menambahkan trailer `Co-Authored-By` atau atribusi AI apa pun.
* Hanya perintah **read-only** (`git status`, `git diff`, `git log`) yang diperbolehkan. Pemilik repo commit dan push manual.

## 2. Aturan Ruang Lingkup (Anti-Ngelantur)

* Kerjakan **HANYA** satu tahap (`B1`, `B2`, atau `B3`) sesuai prompt sesi ini.
* **DILARANG** menyentuh:
  * `supabase/` (tidak ada migrasi DB baru untuk B1–B3).
  * `web/src/components/community/`, `mobile/lib/features/community/`, `mobile/lib/features/chat/` (fitur Komunitas yang sudah stabil).
  * `mobile/lib/sources/net/` (`DohResolver`, `AddressGuard`, `SourceCookieJar`, `source_http.dart`).
* **DILARANG mengarang endpoint API Shinigami.** Jika endpoint ranking harian/mingguan/rekomendasi di `api.shinigami.io/v1` belum terverifikasi dari kode `shinigami_adapter.dart`, gunakan fallback bersih ke metode `getPopular()` / `getLatestUpdates()` yang sudah terbukti jalan, dan beri komentar singkat agar mudah diganti.
* **Wajib menjaga batas `server-only` di Next.js:**
  * Komponen `"use client"` (seperti `SpotlightCarousel.tsx`, `RankingStrip.tsx`, dan skeleton-nya) **TIDAK BOLEH** mengimpor `Skeletons.tsx`, `ComicGrid.tsx`, atau `lib/sources/registry.ts` / `komga.ts`.
  * Kirim data dari Server Component (`page.tsx`) sebagai props plain serializable ke Client Component.

## 3. Peta File Resmi

### Tahap B1 — Kontrak & Aggregator Sumber

* **Mobile (`mobile/lib/sources/`):**
  * `source_adapter.dart` — tambah `enum RankingTab { recommended, daily, weekly, allTime }` dan default method / extension atau method opsional `getRanking(RankingTab tab, {int page = 1})` & `getSpotlight({int limit = 10})` dengan default fallback ke `getPopular()` / `getLatestUpdates()` agar adapter lama/fake tes tidak pecah.
  * `adapters/shinigami_adapter.dart` — override `getRanking` / `getSpotlight` bila endpoint terverifikasi di kode yang ada; kalau tidak, pakai fallback aman yang sudah teruji.
  * `source_manager.dart` (atau file baru `home_feed.dart` di `mobile/lib/sources/`) — helper `loadHomeSpotlight()` & `loadHomeRanking(RankingTab tab)` yang:
    1. Memanggil semua adapter aktif **non-MangaDex** (`id != 'mangadex'`).
    2. Menggabungkan (*interleave* round-robin) + deduplikasi judul ternormalisasi (`title_match.dart` bila cocok).
    3. Jika **semua** sumber non-MangaDex gagal/kosong → **fallback darurat** ke `mangadex`.
* **Web (`web/src/lib/sources/`):**
  * `types.ts` — tambah `export type RankingTab = "recommended" | "daily" | "weekly" | "all_time"`, serta metode opsional `getRanking?(tab: RankingTab, limit?: number)` dan `getSpotlight?(limit?: number)` pada `ComicSourceProvider`.
  * `registry.ts` — tambah `getSpotlight(limit = 10)` & `getRanking(tab, limit = 12)` yang mengambil dari **seluruh** `providers` aktif (interleave + dedup judul + partial failure safe + pengayaan `getStats` untuk badge rating bila tersedia).

### Tahap B2 — UI Beranda APK

* **Mobile (`mobile/lib/features/home/`):**
  * `widgets/spotlight_carousel.dart` — coverflow carousel (`PageView.builder` + `viewportFraction` \~0.62–0.72 + `Transform.scale` & opacity halus untuk kartu kiri/kanan + badge rating + judul + shimmer skeleton).
  * `widgets/ranking_strip.dart` — 4 tab pill (`Rekomendasi`, `Rank Harian`, `Rank Mingguan`, `Rank All Time`) + `ListView.builder` horizontal bernomor urut (`1`, `2`, `3`, ...) + shimmer skeleton + `AnimatedSwitcher`.
  * `home_screen.dart` — pasang `SpotlightCarousel` & `RankingStrip` (jaga seluruh fitur existing: `HomeSearch`, `AccountHeader`, `ChatPreview`, `RecentReads`, grid `Populer`).
  * `mobile/lib/features/comic/providers.dart` (hanya bila perlu menambah provider `homeSpotlightProvider` & `homeRankingProvider`).
* **Tes:** `mobile/test/home_feed_test.dart` (unit test dedup, interleave, prioritas non-MangaDex, dan fallback darurat MangaDex).

### Tahap B3 — UI Beranda Web

* **Web (`web/src/components/home/`):**
  * `HomeSkeletons.tsx` — **khusus client-safe** (zero `server-only` import): `SpotlightSkeleton` & `RankingStripSkeleton`.
  * `SpotlightCarousel.tsx` (`"use client"`) — coverflow 3D ringan pakai CSS transform/scroll-snap, kartu tengah paling besar/terang, tombol panah `<` `>`, badge rating, auto-slide jeda saat hover.
  * `RankingStrip.tsx` (`"use client"`) — 4 tab pill (`Rekomendasi`, `Rank Harian`, `Rank Mingguan`, `Rank All Time`) + strip horizontal bernomor + tombol panah `<` `>` + transisi fade-up halus.
* **Page:** `web/src/app/(app)/page.tsx` — fetch Spotlight & data Ranking di Server Component (pakai `<Suspense fallback={<...Skeleton />}>`), kirim plain props ke komponen client, pertahankan chip filter + `ComicGrid` + `Pagination` di bawahnya.

## 4. Konvensi Flutter, Dart & Next.js

* **Dart:**
  * `.clamp(...)` bertipe `num` → selalu tambahkan `.toInt()` bila masuk ke `int`.
  * Hindari `const_with_non_const` dan unused import.
  * Tidak perlu menambah package baru di `mobile/pubspec.yaml` (`PageView`, `Transform.scale`, `ListView`, dan `Skeleton` existing sudah cukup).
  * Jangan ubah signature abstract wajib pada `ComicSourceAdapter` tanpa default implementation, supaya `FakeSourceAdapter` di `mobile/test/` tidak rusak.
* **Web:**
  * Gunakan token Tailwind existing dari `tailwind.config.js` (`bg-bg`, `bg-card`, `bg-lift`, `border-line`, `bg-blue`, `text-cyan`, `text-mute`, `text-dim`, kelas `.skeleton` dan `.enter`).
  * Pastikan tidak ada *hydration mismatch* dan tidak ada `server-only` masuk ke `"use client"`.

## 5. Verifikasi & Format Laporan Akhir

* Jika Flutter SDK tidak tersedia di mesin lokal, nyatakan jujur di baris pertama (CI `android-debug.yml` akan memverifikasi).
* Jika `web/node_modules` tidak tersedia di mesin lokal, nyatakan jujur bahwa `npm run build` diverifikasi oleh Vercel.
* Akhiri dengan: (1) daftar file ditambah/diubah, (2) status verifikasi jujur, dan (3) checklist tes manual singkat.
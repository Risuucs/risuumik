# PRD — Beranda Spotlight Coverflow & Strip Ranking Horizontal (RisuuMik)

> Disarankan ditaruh di repo sebagai `docs/beranda/PRD.md` agar tidak menimpa `PRD.md` root maupun `docs/komunitas/PRD.md`.

## 1. Latar Belakang & Tujuan

Halaman Beranda saat ini masih sederhana:

* **APK (`mobile/`):** `HomeScreen` menampilkan `HomeSearch`, `AccountHeader` + `ChatPreview` + `RecentReads` (saat login), lalu grid `Populer` 3 kolom.
* **Web (`web/`):** `src/app/(app)/page.tsx` menampilkan chip filter (`Terbaru`, `Populer`, `Manhwa`, `Manhua`, `Manga`) langsung ke grid 5 kolom dari **MangaDex**.

Referensi UX yang diinginkan (terinspirasi dari Beranda Shinigami, **tanpa iklan**):

1. **Coverflow / Carousel Spotlight** di bagian atas Beranda (kartu tengah paling besar & terang, kartu kiri-kanan mengecil dan agak redup, geser halus + badge rating + judul).
2. **Strip Ranking Horizontal** dengan 4 tab: **`Rekomendasi`**, **`Rank Harian`**, **`Rank Mingguan`**, dan **`Rank All Time`** (lengkap dengan nomor urut `1`, `2`, `3`, ... + tombol geser `<` `>` di desktop).

**Sumber data (tanpa tabel Supabase baru):**

* Seluruh data **Spotlight & Ranking** diambil langsung dari **adapter sumber komik**, **bukan** dari aktivitas pembaca internal Risuumik.
* **APK (`mobile/`):** Memprioritaskan sumber aktif **selain MangaDex** (`shinigami`, `kiryuu`, dan sumber non-MangaDex baru di masa depan). **Fallback darurat ke `mangadex`** hanya jika seluruh sumber non-MangaDex gagal/diblokir/kosong.
* **Web (`web/`):** Mengambil dari **semua** provider aktif di `web/src/lib/sources/registry.ts` (saat ini `mangadex`, dan otomatis ikut terisi begitu sumber baru didaftarkan).

## 2. Kebutuhan Fungsional

### F1. Kontrak Ranking & Spotlight Plug-and-Play (Web & Mobile)

* Mendefinisikan tipe ranking standar:
  * `recommended` → tab **`Rekomendasi`**
  * `daily` → tab **`Rank Harian`**
  * `weekly` → tab **`Rank Mingguan`**
  * `all_time` → tab **`Rank All Time`**
* **Auto-fallback per sumber:**
  * Sumber yang memiliki endpoint ranking asli per periode (mis. `Shinigami` di APK, jika endpoint tersedia di `api.shinigami.io/v1`) mengembalikan data asli dari endpoint tersebut.
  * Sumber yang belum memiliki endpoint periode asli (mis. `Kiryuu`, `MangaDex`, atau sumber HTML baru) otomatis fallback:
    * `recommended` → `rating` (web) / `popular` (mobile)
    * `daily` → `latest`
    * `weekly` → `latest` + `popular` (atau `popular` halaman 1)
    * `all_time` → `popular`
* **Gabung lintas sumber (interleave + deduplikasi):**
  * Menggabungkan item secara bergantian (round-robin) dari sumber yang berhasil merespons.
  * Deduplikasi berdasarkan kunci judul yang dinormalisasi (`lowercase` + buang simbol) agar komik yang sama dari `Shinigami` dan `Kiryuu` tidak muncul dua kali.
  * Jika suatu sumber gagal/timeout, sumber lain yang berhasil tetap ditampilkan (partial success).

### F2. Coverflow / Carousel Spotlight

* Menampilkan **6–10 komik unggulan** di bagian atas Beranda.
* **Visual:** Kartu tengah lebih besar (`scale: 1.0`, terang penuh), kartu kiri & kanan lebih kecil (`scale: ~0.82–0.86`, sedikit redup/opacity).
* **Info di kartu:** Sampul, badge rating (jika tersedia dari sumber, mis. `★ 8.5`), badge sumber/tipe (opsional ringkas), judul komik.
* **Interaksi:** Swipe/drag halus (mobile & web), tombol panah `<` `>` (web desktop), auto-slide opsional yang berhenti saat disentuh/di-hover, dan klik/tap membuka halaman detail komik.
* **Loading state:** Skeleton shimmering (bukan teks polos `"Memuat..."`).

### F3. Strip Ranking Horizontal

* 4 tab pill: **`Rekomendasi`**, **`Rank Harian`**, **`Rank Mingguan`**, **`Rank All Time`**.
* **Layout kartu horizontal:** Daftar geser ke samping menampilkan sampul, **nomor urut besar** (`1`, `2`, `3`, ...), judul, badge tipe/status singkat, dan chapter terbaru (jika ada).
* **Desktop Web:** Tombol panah kiri/kanan `<` `>` untuk menggeser strip dengan mulus.
* **Mobile APK:** Scroll horizontal alami dengan *snap* ringan.
* **Loading state:** Skeleton horizontal saat awal memuat dan *cross-fade* halus saat berpindah tab (tanpa flicker tinggi layout).

### F4. Penempatan di Beranda

* **APK (`HomeScreen`):**
  1. `HomeSearch`
  2. `GuestInvite` / `AccountHeader` + `ChatPreview` + `RecentReads` (tetap dipertahankan)
  3. **Spotlight Coverflow** *(baru)*
  4. **Strip Ranking Horizontal** *(baru)*
  5. Grid `Populer` / `Terbaru` existing *(dipertahankan)*
* **Web (`src/app/(app)/page.tsx`):**
  1. **Spotlight Coverflow** *(baru)*
  2. **Strip Ranking Horizontal** *(baru)*
  3. Chip filter (`Terbaru`, `Populer`, `Manhwa`, `Manhua`, `Manga`) + `ComicGrid` + `Pagination` existing *(dipertahankan)*

## 3. Non-Goals (Di Luar Cakupan)

* Tidak membuat tabel/migrasi **Supabase** baru.
* Tidak menghitung ranking dari tabel `reading_history` internal Risuumik.
* Tidak menambahkan iklan/banner judol atau fitur Premium.
* Tidak mengubah alur `Komunitas`, `Pustaka`, `Reader`, atau sistem EXP.
* Tidak menambahkan adapter sumber web baru (Kiryuu/Shinigami tetap belum ada di `web/` pada tahap ini; hanya menyiapkan kontrak siap pakai).

## 4. Kriteria Selesai (Acceptance Criteria)

1. **APK:** Spotlight & Ranking mengambil dari `shinigami` + `kiryuu` (dan otomatis mengabaikan `mangadex` selama minimal 1 sumber non-MangaDex berhasil).
2. **APK Fallback Darurat:** Jika `shinigami` dan `kiryuu` sama-sama gagal/kosong, otomatis menampilkan data dari `mangadex` tanpa layar kosong atau crash.
3. **Web:** Spotlight & Ranking mengambil dari semua provider aktif di `registry.ts` (saat ini `mangadex`), dan otomatis menyertakan provider baru begitu didaftarkan tanpa mengubah kode UI Beranda.
4. Kedua platform menampilkan **Skeleton loading** (bukan teks polos) dan **transisi halus** saat pindah tab.
5. `web/` lolos `npm run build` di Vercel; `mobile/` lolos `flutter analyze` & `flutter test` di GitHub Actions `android-debug.yml`.

## 5. Roadmap Eksekusi (3 Tahap)

| Tahap | Nama | Fokus Utama | Target |
| :--- | :--- | :--- | :--- |
| **B1** | Kontrak & Aggregator | Tambah tipe `RankingTab`, metode opsional di `ComicSourceAdapter` & `ComicSourceProvider`, helper `interleave + dedup`, dan fallback darurat MangaDex di APK | `mobile/lib/sources/` + `web/src/lib/sources/` |
| **B2** | UI Beranda APK | Widget `SpotlightCarousel` & `RankingStrip` (shimmer skeleton, snap scroll, fallback error), pasang di `HomeScreen` + widget test | `mobile/lib/features/home/` + `mobile/test/` |
| **B3** | UI Beranda Web | Komponen `SpotlightCarousel.tsx` & `RankingStrip.tsx` (tombol `<` `>`, skeleton shimmer, fade transition, client-safe tanpa bocor `server-only`), pasang di `src/app/(app)/page.tsx` | `web/src/components/home/` + `web/src/app/(app)/page.tsx` |

Kerjakan **1 tahap per sesi** (chat baru di Antigravity) agar diff kecil, bersih, dan langsung hijau di CI/Vercel.
# ARCHITECTURE — Beranda Spotlight Coverflow & Strip Ranking Horizontal (RisuuMik)

> Disarankan ditaruh di repo sebagai `docs/beranda/ARCHITECTURE.md` agar tidak menimpa `ARCHITECTURE.md` root maupun `docs/komunitas/ARCHITECTURE.md`.

## 1. Gambaran Umum Alur Data

Tidak ada perubahan database Supabase. Seluruh data berasal langsung dari adapter sumber komik yang sudah ada (dan otomatis menyertakan sumber baru yang didaftarkan nanti).

```
APK (Flutter)                              Web (Next.js App Router)
HomeScreen                                 src/app/(app)/page.tsx (Server)
├── SpotlightCarousel (coverflow)          ├── <Suspense> SpotlightCarousel
├── RankingStrip (4 tab)                   ├── <Suspense> RankingStrip (4 tab)
└── HomeSearch / RecentReads / Populer     └── Filter Chips + ComicGrid (existing)
        │                                          │
        ▼                                          ▼
home_feed.dart (Aggregator)                src/lib/sources/registry.ts
├── Sumber aktif != 'mangadex'             └── Semua `providers` aktif
│   (shinigami, kiryuu, + sumber baru)         (saat ini mangadex, + sumber baru)
└── Fallback darurat ke 'mangadex'         └── getStats() -> badge rating opsional
    jika SEMUA non-MangaDex gagal/kosong
```

## 2. Desain Kontrak Adapter & Fallback

### 2.1 Mobile (`mobile/lib/sources/source_adapter.dart`)

```dart
enum RankingTab { recommended, daily, weekly, allTime }
```

Gunakan **default method** pada base class atau extension/mixin agar adapter lama & `FakeSourceAdapter` di tes **tidak pecah**:

* `Future<ComicList> getRanking(RankingTab tab, {int page = 1})`
  * Default mapping bila sumber tidak override:
    * `RankingTab.recommended` → `getPopular(page: page)`
    * `RankingTab.daily` → `getLatestUpdates(page: page)`
    * `RankingTab.weekly` → `getPopular(page: page)`
    * `RankingTab.allTime` → `getPopular(page: page)`
* `Future<List<ComicItem>> getSpotlight({int limit = 10})`
  * Default mapping: ambil halaman 1 dari `getPopular(page: 1)` lalu `take(limit)`.

### 2.2 Aturan Aggregator Mobile (`home_feed.dart`)

1. Ambil daftar adapter aktif dari `SourceManager`.
2. Pisahkan:
   * `primaryAdapters = active.where((a) => a.id != 'mangadex')`
   * `fallbackAdapter = active.firstWhereOrNull((a) => a.id == 'mangadex')`
3. Jalankan `Future.wait` (dengan guard `try/catch` per adapter sehingga 1 sumber gagal tidak menjatuhkan yang lain).
4. **Interleave (round-robin):**
   * Ambil item index 0 dari tiap sumber yang berhasil, lalu index 1, dst.
   * Deduplikasi dengan normalisasi judul (`toLowerCase()`, buang karakter non-alfanumerik, rapikan spasi).
   * Batasi hasil (Spotlight: `10` item; Ranking per tab: `12–15` item).
5. **Emergency Fallback:**
   * Jika hasil gabungan dari `primaryAdapters` kosong (`isEmpty`) **dan** `fallbackAdapter != null`, jalankan query ke `mangadex` dan tandai `usedFallback: true` (bisa ditampilkan sebagai caption halus atau diabaikan tanpa merusak UI).

### 2.3 Web (`web/src/lib/sources/types.ts` & `registry.ts`)

```ts
export type RankingTab = "recommended" | "daily" | "weekly" | "all_time";

export interface RankedComic extends ComicSummary {
  rating?: number | null;
  follows?: number | null;
}
```

Tambahkan metode **opsional** di `ComicSourceProvider`:

```ts
getSpotlight?(limit?: number): Promise<ComicSummary[]>;
getRanking?(tab: RankingTab, limit?: number): Promise<ComicSummary[]>;
```

Di `registry.ts`:

* `getSpotlight(limit = 10)`: panggil `p.getSpotlight?.(limit)` atau fallback `p.list({ sort: "popular", page: 1 })` untuk setiap provider di `providers`. Interleave + dedup judul + perkaya `rating`/`follows` melalui `p.getStats(ids)` (batasi per provider & tangani error dengan aman).
* `getRanking(tab, limit = 12)`: panggil `p.getRanking?.(tab, limit)` atau fallback mapping:
  * `"recommended"` → `sort: "rating"`
  * `"daily"` → `sort: "latest"`
  * `"weekly"` → `sort: "popular"` (atau gabungan `latest` + `popular` yang didedup)
  * `"all_time"` → `sort: "popular"`
* Kembalikan plain serializable array `RankedComic[]` sehingga aman dikirim dari Server Component ke Client Component tanpa menarik `import "server-only"`.

## 3. Desain UI & Performa

### 3.1 Spotlight Coverflow

* **Mobile (`spotlight_carousel.dart`):**
  * `PageController(viewportFraction: 0.60, initialPage: 1)` (atau `0` jika item `< 3`).
  * `AnimatedBuilder` menghitung `distance = (page - index).abs().clamp(0.0, 1.0)`.
  * `scale = 1.0 - (distance * 0.16)` (tengah `1.0`, kiri/kanan `0.84`).
  * `opacity = 1.0 - (distance * 0.35)` (tengah `1.0`, kiri/kanan `0.65`).
  * Tinggi tetap (mis. `250–280px`) supaya tidak memicu *layout shift*.
  * Auto-slide setiap 5 detik (`Timer.periodic`) yang di-pause saat user sedang swipe/drag.
* **Web (`SpotlightCarousel.tsx`):**
  * Zero library eksternal (murni React state + CSS transform + drag/pointer/touch support).
  * Desktop menampilkan 5–7 kartu berjejer (tengah paling besar + glow halus, kiri-kanan mengecil & lebih gelap) + tombol panah `<` `>`.
  * Mobile web menampilkan kartu tengah dengan *peek* kartu kiri/kanan (`scroll-snap`).
  * Hormati `prefers-reduced-motion`.

### 3.2 Strip Ranking Horizontal

* 4 tab:
  1. `Rekomendasi` (`recommended`)
  2. `Rank Harian` (`daily`)
  3. `Rank Mingguan` (`weekly`)
  4. `Rank All Time` (`all_time`)
* **Web (`RankingStrip.tsx`):**
  * Terima data keempat tab sebagai props plain (`Record<RankingTab, RankedComic[]>`) dari Server Component sehingga **pindah tab instan tanpa request ulang/loading kaku**.
  * Bungkus konten aktif dengan `key={activeTab}` dan kelas animasi `.enter` (fade-up halus).
  * Tombol `<` dan `>` menggeser container horizontal dengan `scrollBy({ left: ±offset, behavior: "smooth" })`.
* **Mobile (`ranking_strip.dart`):**
  * Riverpod `homeRankingProvider(RankingTab)` sehingga hasil tiap tab ter-cache selama sesi (pindah balik ke tab yang pernah dibuka langsung instan).
  * Transisi antar tab memakai `AnimatedSwitcher` + shimmer skeleton saat tab belum selesai memuat.

### 3.3 Pemisahan `server-only` (Next.js)

* `web/src/components/home/HomeSkeletons.tsx` — **zero** import ke `Skeletons.tsx`, `ComicGrid.tsx`, atau `lib/sources/registry.ts`.
* `SpotlightCarousel.tsx` & `RankingStrip.tsx` hanya boleh mengimpor tipe (`import type { RankedComic, RankingTab }`) dan `HomeSkeletons.tsx` / komponen client-safe lainnya.

## 4. Rencana Pengujian & Verifikasi

| Tahap | Verifikasi |
| :--- | :--- |
| **B1** | Unit test `home_feed_test.dart` (dedup judul, interleave round-robin, exclude `mangadex` saat non-MangaDex berhasil, emergency fallback ke `mangadex` saat semua non-MangaDex gagal). |
| **B2** | `flutter analyze` & `flutter test` hijau di GitHub Actions `android-debug.yml`; tes manual Spotlight & 4 tab Ranking di perangkat Android. |
| **B3** | Build **Vercel** hijau (pastikan tidak ada error `server-only` / hydration); tes manual geser Spotlight, tombol `<` `>`, dan perpindahan 4 tab Ranking di desktop & mobile web. |
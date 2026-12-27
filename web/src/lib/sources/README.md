# Sumber komik

UI hanya bergantung pada `types.ts`. Menambah sumber tidak perlu mengubah komponen.
Hanya untuk sumber resmi, berizin, atau server milik sendiri.

## Menambah provider

1. Buat `nama.ts` berisi kelas `implements ComicSourceProvider` (awali dengan `import "server-only"`).

   | Method | Isi |
   |---|---|
   | `list(filter)` | Daftar komik per halaman. Filter yang tidak didukung: kembalikan daftar kosong. |
   | `getGenres()` | ID genre hanya berlaku untuk sumber ini. |
   | `getDetail(id)` | `url: null` bila alamat sumber tidak boleh dipublikasikan. |
   | `getStats(ids)` | `{}` bila tidak ada statistik. |
   | `getLatestChapters(id, count, language?)` | Terbaru dulu, untuk kartu. |
   | `getChapters(id, language?)` | Semua chapter, terbaru dulu. |
   | `getChapter(chapterId)` | Chapter beserta `comicId` dan `comicTitle`. |
   | `getPages(chapterId)` | URL halaman lewat `/api/img`. |
   | `coverFor(id)` | Alamat sampul tanpa memanggil sumber, atau `null`. |

   Lempar `SourceError(pesan, status)`; 404/400 menjadi halaman "tidak ada".
   Pesan error tampil ke pengunjung: jangan memuat alamat server atau kunci.

2. Daftarkan di `registry.ts`. Sumber yang butuh konfigurasi hanya didaftarkan bila env-nya sah.

## Format ID

- Komik: `sourceId:comicId` (`/komik/...`, `chapter_comments.comic_key`).
- Chapter: `sourceId:chapterId` (`/baca/...`).
- Database: `source_id`, `comic_slug`, `chapter_slug`, sama dengan aplikasi Android.
- `sourceId` tidak boleh mengandung `:` dan tidak boleh diganti setelah dipakai.

## Aturan gambar (`images.ts`, `app/api/img/route.ts`)

- Host publik: tambahkan ke `allowedImage` secara eksplisit (HTTPS, path gambar saja).
- Server milik sendiri: rujuk dengan path (seperti `komgaImage`); host hanya dari env.
- Proxy tidak mengikuti redirect dan hanya meneruskan JPEG, PNG, GIF, WebP.

## Komga

Env server: `KOMGA_URL` (mis. `https://komga.domainmu.id`) dan `KOMGA_API_KEY`.
Tanpa keduanya Komga tidak tampil. Alamat lokal/privat ditolak.

**Siapa pun yang membuka web bisa membaca isi pustaka yang dapat diakses kunci itu.**
Buat akun Komga khusus dengan akses hanya ke pustaka yang boleh dibagikan ke publik.

Belum didukung: filter tipe dan bahasa (Komga dikosongkan), urutan populer/rating
(memakai terbaru), EPUB teks.

# Desain Prompt 3: Mesin Sumber, DoH, dan Sumber Lewat JSON

Status: menunggu persetujuan. 25 Des 2026.

## Maksud
RisuuMik harus bisa mengambil daftar komik, pencarian, detail, daftar chapter, dan alamat gambar halaman langsung dari sumber eksternal, tanpa menyimpan komik di server sendiri. Sumber resmi (MangaDex) dibawa app. Sumber lain dimuat user sendiri lewat berkas JSON dari luar repo, supaya repo publik, APK, dan web tidak memuat nama, domain, atau selektor situs yang rawan DMCA.

## Cakupan
**Masuk (tahap pertama Prompt 3):**
- Kontrak `ComicSourceAdapter`, model data, hierarki error sumber.
- Klien HTTP dengan DNS-over-HTTPS (DoH): Cloudflare, Google, atau nonaktif; pilihan tersimpan di HP.
- `MangaDexAdapter` (API resmi).
- `ConfigurableHtmlAdapter` generik: selektor, baseUrl, dan mirror/fallback domain dibaca dari JSON.
- `SourceManagerService`: pencarian paralel lintas sumber aktif, pengelompokan judul mirip, dan pencarian alternatif sumber untuk satu judul (dasar tombol Sumber di Prompt 4).
- Pemuatan JSON dari URL, berkas lokal, tempel teks, dan deep link `risuumik://install-ext?url=...`; penyimpanan lokal; validasi.
- Layar Pengaturan Sumber (daftar, aktif/nonaktif, hapus, impor, pilihan DoH) dan layar uji sumber.
- Pesan jelas dan tombol "Buka di browser" bila situs meminta verifikasi (CAPTCHA/Cloudflare).
- Skema JSON, satu contoh netral, tes dengan fixture HTML fiktif.

**Tidak masuk:** isi Beranda, Jadwal, Riwayat, Koleksi dari data komik; layar detail, reader, unduhan offline, EXP, Presence (Prompt 4); adapter LINE Webtoon dan novel (tidak disebut di cakupan tahap ini); ekstensi berisi kode atau JavaScript; mengisi `comic_schedule_entries`; perubahan web (sesi terpisah: chip nama situs di web diganti generik); membypass CAPTCHA, tantangan Cloudflare, login, atau paywall.

**Anti-tujuan (gagal walau tampak jalan):**
- Kode, tes, fixture, atau contoh memuat nama, domain, atau selektor situs nyata selain MangaDex.
- Config bisa menjalankan kode, atau membuat app mengakses alamat internal (localhost, IP privat, IP literal).
- Config dimuat atau disimpan tanpa user menekan tombol sendiri; deep link memuat otomatis.
- App terlihat melewati tantangan bot, atau terus menembak situs yang sudah menolak.
- Satu sumber yang gagal menggagalkan pencarian semua sumber.
- Permintaan ke MangaDex melebihi batasnya atau memakai User-Agent palsu.
- Konten dewasa MangaDex tampil tanpa pilihan user.
- Kunci rahasia atau config user terkirim ke Supabase.

## Batas bantuan Claude
Claude membangun mesin generik, skema, dan contoh fiktif. Claude **tidak** menulis atau mencocokkan config/selektor untuk situs yang menyebarkan komik tanpa lisensi (termasuk tiga situs non-MangaDex yang disebut user), termasuk dari snapshot HTML. Menyimpan config di luar repo tidak menghilangkan risiko hukum bagi pemilik app. Config nyata Claude bantu hanya untuk sumber resmi atau yang mengizinkan.

## Kendala
- Tidak ada Flutter dan pub.dev diblokir di lingkungan Claude; tes hanya jalan di GitHub Actions. Adapter HTML diuji hanya dengan fixture fiktif.
- Dokumentasi MangaDex tidak terbuka saat desain; endpoint di bawah berasal dari pengetahuan Claude dan harus dicek ulang saat Tugas 3.
- Paket baru (versi belum diverifikasi, CI yang memastikan): `dio`, `html`, `url_launcher`, `file_picker`.
- Aturan kerja lama berlaku: teks UI Indonesia, tema gelap `AppColors`, hanya publishable key, `flutter analyze` bersih, commit oleh user tanpa `Co-Authored-By`, satu tugas per sesi sampai user bilang "lanjut".
- Gambar sumber (cover, halaman) tidak bisa dimuat `Image.network` biasa karena butuh DoH dan header `Referer`.

## Pendekatan
- **A (dipilih user): adapter HTML generik berbasis JSON.** Aturan data murni (selektor CSS, atribut, templat URL). Aman dari eksekusi kode, mudah diuji dengan fixture; selektor bisa diubah tanpa membangun ulang APK.
- B: adapter per situs ditulis di kode. Ditolak: nama dan selektor situs masuk repo publik.
- C: ekstensi berisi JavaScript seperti Mihon. Ditolak: kode eksternal berjalan di app, pekerjaan jauh lebih besar, permukaan serangan lebih luas.
- DoH, pilihan teknis (keputusan Claude): resolve nama lewat DoH lalu sambung ke IP dengan SNI dan verifikasi sertifikat atas nama asli (`HttpClient.connectionFactory`). Ditolak: plugin native (butuh setup native), dan mengganti host URL dengan IP (merusak sertifikat dan SNI).

## Skema JSON sumber (versi 1)
Objek tunggal:
- `schema` (angka, wajib 1), `id` (`^[a-z0-9-]{2,32}$`, unik), `name`, `language` (kode bahasa), `version` (bilangan bulat; versi lebih rendah menolak menimpa tanpa konfirmasi tambahan).
- `mirrors`: 1-5 alamat dasar `https://host` tanpa path, tanpa userinfo, host berupa nama (bukan IP literal), tidak boleh `localhost`, `.local`, atau `.internal`. Urutan = prioritas.
- `headers` (opsional): hanya `Referer`, `Accept-Language`; nilai boleh memuat `{mirror}`.
- Bagian `latest`, `popular`, `search`: `path` (templat dengan `{page}` dan `{query}`), `item` (selektor kartu), `title`, `slug`, `cover`, `latestChapter` (opsional); `hasNext` (opsional).
- `detail`: `path` (`{slug}`), `title`, `cover`, `description`, `status`, `genres`.
- `chapters`: `path` (`{slug}`), `item`, `slug`, `title`, `number`, `date` (opsional).
- `pages`: `path` (`{slug}` = slug chapter), `item`, daftar atribut berurutan (mis. `data-src`, `src`).
- Setiap nilai diambil dengan "pemilih nilai": `selector`, `attr` (`text` atau nama atribut), `regex` (opsional, grup 1), `attrFallback` (opsional).
- Batas: berkas maks 64 KB; regex maks 200 karakter dan dijalankan pada teks maks 2.000 karakter; selektor maks 200 karakter. Bagian yang tidak diisi berarti operasi tidak didukung (`supportsSchedule` selalu salah di tahap ini).
- Slug disimpan sebagai potongan path, bukan URL penuh, sehingga mirror bisa berganti tanpa merusak favorit.

## Perilaku
**Mirror dan error.** Permintaan mencoba mirror sesuai urutan bila gagal sambung, DNS gagal, atau status 5xx; mirror yang berhasil diingat selama sesi. Tantangan bot menghentikan percobaan (tidak lanjut ke mirror lain, tidak diulang). Error dibedakan: jaringan, tantangan (membawa URL untuk dibuka di browser), gagal membaca/parse, tidak ditemukan, terlalu banyak permintaan, tidak didukung.

**Deteksi tantangan.** Status 403/503 dengan header `cf-mitigated`, atau badan halaman yang jelas berupa halaman verifikasi, menjadi error tantangan. Pesan: situs meminta verifikasi, RisuuMik tidak melewatinya; tombol "Buka di browser".

**DoH.** Default Cloudflare. Hanya catatan A dan AAAA; cache sesuai TTL (batas bawah 30 detik, atas 10 menit). Bila DoH gagal (batas 5 detik), permintaan itu jatuh ke DNS sistem tanpa mengubah pilihan user. Permintaan DoH sendiri tidak melewati DoH. Layer ini menyediakan fabrik `HttpClient` yang bisa dipakai Prompt 4 untuk gambar halaman, dan widget `SourceImage` (ambil byte lewat klien ini dengan header sumber, cache memori) dipakai layar uji.

**MangaDex (cek ulang dokumentasi saat Tugas 3).** Dasar `https://api.mangadex.org`; User-Agent khusus `RisuuMik/<versi>`; jeda antar-permintaan menjaga batas sekitar 5 per detik per IP, hormati 429 dan header batas; daftar via `/manga` (urut update terbaru / populer, `includes[]=cover_art`), cari dengan `title`, chapter via `/manga/{id}/feed`, halaman via `/at-home/server/{chapterId}`, cover dari `uploads.mangadex.org`. Bahasa `id` dan `en`. Peringkat konten bawaan `safe` dan `suggestive` saja (keputusan Claude; tanpa gerbang usia di app). Chapter yang di-host di luar MangaDex (tanpa halaman) menjadi "tidak didukung", bukan crash. Slug komik = id MangaDex.

**SourceManagerService.** Pencarian berjalan paralel pada sumber aktif, tiap sumber batas 15 detik; hasil sebagian tetap dikembalikan bersama daftar sumber yang gagal. Judul dinormalisasi (huruf kecil, tanpa tanda baca dan aksen) lalu dikelompokkan bila cukup mirip; ambang ditentukan pelaksana dengan tes yang membuktikan judul berbeda tidak menyatu. `findAlternatives(judul)` mengembalikan kecocokan terbaik per sumber lain.

**Penyimpanan.** Config user disimpan sebagai berkas di folder data app, tidak pernah dikirim ke Supabase. Status aktif per sumber dan pilihan DoH di `shared_preferences`. MangaDex bawaan: bisa dinonaktifkan, tidak bisa dihapus. Config dengan `id` sama ditimpa setelah konfirmasi.

**Memuat config.** Empat jalan: URL (hanya https, maks 64 KB, batas 10 detik, redirect ke non-https ditolak), pilih berkas, tempel teks, dan deep link. Deep link hanya membuka layar impor dengan URL terisi; user menekan "Ambil", melihat pratinjau (nama, bahasa, versi, host mirror, peringatan "muat hanya dari sumber yang kamu percaya"), lalu menekan "Simpan". Tidak ada pemuatan otomatis.

**Layar.**
- Pengaturan: baris `Sumber`. Pengaturan kini bisa dibuka tamu (ikon gear tampil juga untuk tamu); Lapor Kendala dan Keluar hanya tampil bila login (keputusan Claude, karena tamu juga perlu memuat sumber).
- `/pengaturan/sumber`: daftar sumber (nama, bahasa, saklar aktif, versi, hapus), tombol Impor, pilihan DoH (Cloudflare, Google, Nonaktif), tombol "Cari di semua sumber".
- `/pengaturan/sumber/impor`: kolom URL, Pilih berkas, Tempel JSON, pratinjau, Simpan.
- `/pengaturan/sumber/uji/<id>`: tab Terbaru/Populer, kolom cari, grid cover dan judul, ketuk → daftar chapter, ketuk chapter → jumlah halaman dan gambar pertama. Memuat lewat `SourceImage`.
- Deep link membutuhkan intent-filter di `mobile/android/app/src/main/AndroidManifest.xml` (sudah di-commit); Claude menyiapkan berkas hasil ubah, user menggantinya.

## Ketentuan teknis (hasil builder check; keputusan Claude)
- **TLS lewat DoH:** `Socket.startConnect(ip)`, lalu `SecureSocket.secure(socket, host: namaAsli)`; coba tiap alamat berurutan; `onBadCertificate` tidak pernah dipakai.
- **Alamat internal:** diperiksa saat menyambung untuk setiap permintaan (termasuk redirect dan gambar), hasil DoH maupun DNS sistem. Loopback, privat, link-local ditolak. Wajib https. Gambar boleh dari host publik lain (CDN).
- **IP bootstrap DoH ditanam** (1.1.1.1/1.0.0.1, 8.8.8.8/8.8.4.4) dengan nama host untuk SNI. Layar uji menampilkan apakah DoH atau DNS sistem yang dipakai.
- **Deep link:** `redirect` go_router mencocokkan skema `risuumik` dan host `install-ext`, menuju layar impor dengan `url`; Kembali menuju Pengaturan Sumber. Cek saat app tertutup dan terbuka.
- **Kewajiban MangaDex (cek dokumentasi):** kredit MangaDex dan grup scanlation (model chapter punya `scanlationGroup`); tanpa iklan atau layanan berbayar; laporkan hasil muat gambar dari server di luar `mangadex.org`; batas khusus `/at-home/server`; tanpa header `Via`; `offset + limit` maks 10.000.
- **Daftar chapter:** kontrak mengembalikan daftar penuh, terbaru dulu; semua bahasa dan grup ditampilkan berlabel. Skema JSON boleh `{page}` + `hasNext` pada `chapters`, dengan batas halaman.
- **Slug:** path relatif, boleh memuat `/`; `..`, `//`, dan skema ditolak; `{query}` di-URL-encode; URL gambar relatif diselesaikan terhadap URL halaman.
- **Selektor:** dicoba saat impor; yang tidak didukung `package:html` ditolak atau menjadi error parse.
- **Regex config:** dijalankan di isolate yang bisa dihentikan; batas panjang teks saja tidak cukup.

## Tes yang diharapkan
Validasi skema (tolak http, IP literal, host internal, mirror lebih dari 5, regex terlalu panjang, berkas terlalu besar); parser selektor dengan fixture HTML fiktif (daftar, detail, chapter, halaman, atribut cadangan, regex); failover mirror dan tantangan berhenti; DoH dengan transport tiruan (parse, cache, jatuh ke DNS sistem); MangaDex dengan contoh JSON; SourceManager (paralel, gagal sebagian, pengelompokan, judul berbeda tidak menyatu); alur impor dan layar Pengaturan Sumber. Yang tidak bisa diuji otomatis (DoH ke jaringan nyata, deep link, situs nyata) ditutup lewat cek HP.

## Diserahkan ke pelaksana
Nama berkas dan susunan kode, gaya komponen, teks pesan, versi paket, ambang kemiripan judul, cara membatasi regex berbahaya, bentuk persis fabrik klien DoH. Perkiraan tugas (satu per sesi): (1) model, kontrak, skema, validasi; (2) klien DoH, deteksi tantangan, `SourceImage`; (3) MangaDex; (4) `ConfigurableHtmlAdapter` dan fixture; (5) `SourceManagerService`; (6) penyimpanan, impor, Pengaturan Sumber, layar uji, deep link; (7) review akhir dan cek di HP.

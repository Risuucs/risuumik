# Desain Prompt 2, Tahap 2: Profil dan Kelola Pet RisuuMik

Status: menunggu persetujuan. 25 Des 2026.

## Maksud
User yang sudah masuk merasa punya akun yang hidup dan teman baca (Risuu), sehingga ingin kembali. Tahap 2 mengisi layar Profil (login), Kelola Profil, Kelola Pet, dan Pengaturan di atas pondasi Tahap 1. Acuan tampilan: foto referensi profil dari user, disesuaikan ke tema navy-biru RisuuMik.

## Cakupan
**Masuk:**
- Layar Profil (login): header (avatar foto atau huruf awal, username, `tag_code`, `Lvl. X`, chip streak, bilah EXP, tombol Kelola Profil, ikon pengaturan), dua kartu waktu (Bergabung, Umur Akun), tiga kartu statistik (Bab Dibaca, Komik Dibaca, Menit Baca), kartu ringkasan Pet.
- Kelola Profil: ganti foto dan ganti username.
- Kelola Pet: tampilan pet, ganti nama pet, bilah EXP pet, teks penjelasan.
- Pengaturan: hanya tombol Keluar.

**Tidak masuk:** banner, lencana, tag kustom, faksi, email di layar, Komentar, Teman, Suka, lonceng notifikasi, tab aktivitas (`Semua | Komentar | Riwayat`), pangkas foto manual, mood pet dinamis, evolusi pet, pengaturan DoH/kualitas gambar/cache, statistik baca nyata, migrasi SQL baru.

**Anti-tujuan (gagal walau tampak jalan):** klien menulis `exp`, `level`, `pet_level`, `pet_exp`, atau `pet_mood`; kunci rahasia di app; foto di atas 2 MB terunggah; foto lama tetap tampil setelah diganti karena cache; profil akun lama tampil di akun baru.

## Kendala
- Tidak ada Flutter di lingkungan pelaksana. Build dan tes hanya di GitHub Actions; jangan klaim lulus sebelum workflow hijau. Pub.dev tidak bisa diakses dari sana, jadi versi paket baru bisa dipastikan hanya oleh CI.
- Commit dilakukan user. Penulis hanya `Risuucs`, tanpa `Co-Authored-By`.
- Klien hanya boleh mengubah `username`, `avatar_url`, `pet_name` di `profiles` (grant di `0001_profil.sql`). Semua kolom `profiles` boleh dibaca.
- Bucket `avatars`: publik, maks 2 MB, hanya jpeg/png/webp, path wajib `<user_id>/<nama_file>` (`0007_storage.sql`).
- Teks UI bahasa Indonesia, hanya tema gelap, warna dari `AppColors`.
- Eksekusi: satu tugas per sesi, berhenti tiap tugas sampai user bilang "lanjut". Tiap tugas selesai, kirim `point.md` terbaru.

## Pendekatan (foto profil)
- **A (dipilih): pangkas otomatis di Dart.** `image_picker` memilih dari galeri; paket `image` (Dart murni) memotong persegi dari tengah, mengubah ke 512x512 JPEG kualitas sekitar 85, lalu unggah ke `<user_id>/avatar.jpg`. Tanpa setup native. Kekurangan: user tak bisa memilih bagian foto.
- B: `image_cropper` dengan layar pangkas. Ditolak: butuh edit `AndroidManifest.xml` dan tema, berisiko gagal build karena hanya bisa diuji lewat CI.
- C: tanpa pangkas. Ditolak: foto panjang tampil aneh.

## Layar
**Profil (login)**, urut dari atas: header; kartu `Bergabung` (`25 Des 2026`) dan `Umur Akun` (`0 hr`, `N hr` bila di bawah 1 bulan, selain itu `N bln N hr`; kedua tanggal menurut WIB); judul `STATISTIK` dan tiga kartu `0`; kartu Pet (avatar Risuu, nama pet, `Lvl. N`) yang membuka Kelola Pet. Ikon pengaturan membuka `/pengaturan`.

**Kelola Pet:** maskot Risuu, nama dengan ikon ubah, `Lvl. N`, `EXP x / 500` dengan bilah, `Suasana: senang` (selalu, karena `pet_mood` hanya bisa diubah server), dan teks: Risuu tumbuh saat kamu selesai membaca chapter. Nama pet 1-20 karakter (batas database), di-trim, tersimpan langsung.

**Kelola Profil:** foto (ketuk untuk ganti) dan field username (1-30 karakter, di-trim, validasi sama dengan Daftar). Username tidak harus unik karena ada `tag_code`.

**Pengaturan:** tombol Keluar.

Tamu tidak melihat layar-layar ini. Pada keadaan gagal memuat profil, layar Profil tetap menampilkan `Gagal memuat profil.`, `Coba lagi`, dan `Keluar` seperti Tahap 1.

## Data dan perilaku
- Profil memuat: username, tag_code, avatar_url, exp, level, streak_days, pet_name, pet_level, pet_exp, created_at.
- Bilah EXP akun dan pet: `exp % 500` dari 500 (konstanta sama dengan `c_per_level` di server).
- `ProfileRepository` ditambah penyimpanan username dan nama pet; setelah sukses, profil dimuat ulang.
- Foto: antarmuka pemilih foto (tiruan di tes) dan fungsi murni yang menyiapkan JPEG. URL publik disimpan ke `avatar_url` dengan penanda versi (misalnya `?v=<waktu>`) supaya cache tidak menampilkan foto lama.
- Statistik baca: satu antarmuka yang sementara mengembalikan `0` untuk bab, komik, menit. Prompt 4 menggantinya lewat migrasi (fungsi hitung, kolom waktu baca).
- Bulan memakai singkatan Indonesia buatan sendiri (Jan, Feb, Mar, Apr, Mei, Jun, Jul, Agu, Sep, Okt, Nov, Des), tanpa paket `intl`.
- Rute di luar shell: `/profil/kelola`, `/profil/pet`, `/pengaturan`.
- Kesalahan (tanpa internet, foto tak terbaca atau format tak didukung, gagal menyimpan) tampil sebagai pesan bahasa Indonesia; tombol nonaktif selama proses.
- Keputusan pelaksana yang kuambil: Keluar pindah ke Pengaturan pada tampilan normal, tetapi tetap ada di keadaan gagal memuat.

## Tes yang diharapkan
Profil login (nilai tiap bagian, statistik `0`, kartu Pet); hitungan Bergabung dan Umur Akun (termasuk batas bulan dan pergantian hari WIB); Kelola Pet (validasi 1-20, trim, tersimpan, teks penjelasan); Kelola Profil (validasi username, alur foto dengan pemilih tiruan, hasil JPEG tidak di atas 2 MB); Pengaturan (Keluar); ganti akun tidak membawa profil lama.

## Diserahkan ke pelaksana
Versi paket, susunan file dan nama berkas, gaya komponen dan ilustrasi maskot Risuu (dari logo baru), teks pesan, serta pembagian tugas (perkiraan lima: lapisan data; layar Profil dan Pengaturan; Kelola Pet; Kelola Profil dan foto; review akhir).

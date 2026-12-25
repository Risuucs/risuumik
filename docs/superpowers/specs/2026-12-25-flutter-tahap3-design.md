# Desain Prompt 2, Tahap 3: Global Chat, Beranda, dan Lapor Kendala

Status: menunggu persetujuan. 25 Des 2026.

## Maksud
RisuuMik terasa ramai sehingga user ingin kembali, dan pemilik app menerima laporan bug langsung dari user.

## Cakupan
**Masuk:** migrasi 0009, layar Global Chat (real-time), Beranda (header akun dan baris pratinjau chat), Lapor Kendala.

**Tidak masuk:** lapor/blokir pesan atau user, admin di app, edit pesan, balasan, gambar di chat, riwayat di atas 50 pesan terakhir, notifikasi push, lonceng, Teman, Suka, komentar chapter, pencarian, banner, dan daftar komik (menunggu Prompt 3), lampiran gambar pada laporan, balasan atas laporan.

**Anti-tujuan (gagal walau tampak jalan):** batas spam bisa diakali (termasuk dengan menghapus pesan lalu mengirim lagi); user bisa membaca laporan; tamu bisa membaca chat atau melapor; pesan akun lama tampil setelah ganti akun; app memuat gambar dari alamat sembarang milik user lain; kunci rahasia di app.

## Kendala
- Tidak ada Flutter di lingkungan pelaksana dan pub.dev diblokir. Build dan tes hanya di GitHub Actions.
- Migrasi dijalankan user di Supabase SQL Editor, sebelum APK baru dipakai. Migrasi 0001-0008 tidak diubah.
- Commit oleh user, penulis hanya `Risuucs`, tanpa `Co-Authored-By`.
- Teks UI bahasa Indonesia, tema gelap, warna dari `AppColors`.
- Satu tugas per sesi, berhenti sampai user bilang "lanjut", kirim `point.md` tiap tugas.

## Pendekatan
- **A (dipilih user):** app menulis langsung ke tabel; batas ditegakkan trigger database; pesan baru lewat Supabase Realtime. Kode paling sedikit, tabel dan izin chat sudah siap.
- B: kirim lewat RPC, izin insert dicabut. Sama aman, tetapi mengubah izin yang sudah jalan.
- C: lewat server Vercel. Aturan mudah diubah, tetapi chat bergantung pada web dan lebih lambat.

## Database (migrasi 0009)
**Pembatas chat (disetujui user):** 1 pesan per 3 detik dan maksimal 20 pesan per 60 detik, per akun. Dihitung dari catatan kirim di tabel privat (bukan dari `global_messages`, karena user boleh menghapus pesannya). Dua kiriman serentak dari akun yang sama tidak boleh lolos bersamaan. Penolakan memakai pesan error yang bisa dibedakan app: terlalu cepat, dan batas per menit. Pesan yang hanya berisi spasi, tab, atau baris baru ditolak oleh trigger (bukan check baru, supaya baris lama tidak menggagalkan migrasi).

**Tabel `bug_reports`:** `id`, `user_id` (menjadi null bila akun dihapus, laporan tetap ada), `category` (`bug`, `akun`, `chat`, `lainnya`), `description` (10-1000 karakter setelah trim), `app_version` (maks 20 karakter), `created_at`. RLS aktif. `authenticated` hanya boleh insert (`user_id`, `category`, `description`, `app_version`) atas nama sendiri; tidak boleh select, update, delete. `anon` tanpa akses. `id` dan `created_at` tidak bisa diisi klien. Batas 3 laporan per jam per akun (disetujui user), dengan cara yang sama seperti chat. Pemilik membaca dan menghapus lewat Table Editor.

## Layar
**Beranda, user login:** header (avatar, username, `Lvl. X`, bilah EXP `x / 500`), lalu baris pratinjau chat (pil `Global`, avatar pengirim, satu baris pesan terbaru, badge belum dibaca), lalu keadaan kosong `Belum ada komik`. Ketuk baris membuka Global Chat. Tanpa pesan: `Belum ada pesan. Mulai obrolan.`
**Beranda, tamu:** ajakan masuk untuk ikut Global Chat (ketuk menuju Masuk), lalu keadaan kosong.

**Global Chat (`/chat`, di luar shell, hanya login):** 50 pesan terakhir, terbaru di bawah. Tiap pesan: avatar, username, isi, jam WIB (tanggal bila bukan hari ini). Pesan sendiri di kanan. Kolom ketik 1-500 karakter (dihitung per karakter, di-trim) dan tombol kirim. Tekan lama pesan sendiri lalu konfirmasi untuk menghapus. Saat keluar atau ganti akun, layar ditinggalkan.

**Lapor Kendala (di Pengaturan):** pilihan kategori (Bug, Akun, Chat, Lainnya; default Bug), deskripsi, tombol Kirim. Versi app ikut terkirim. Sukses: kembali ke Pengaturan dengan pesan `Laporan terkirim. Terima kasih.`

## Perilaku
- Pesan baru dan penghapusan muncul tanpa muat ulang, di Beranda dan di Global Chat. Satu pesan tidak tampil dua kali. Kejadian hapus dicocokkan lewat `id`; profil pengirim pesan baru diambil terpisah.
- Setelah koneksi putus atau app kembali ke depan, daftar dimuat ulang, karena Realtime tidak mengulang kejadian yang terlewat.
- Gagal kirim (chat maupun laporan): teks tetap di kolom, pesan bahasa Indonesia, tombol aktif lagi. Permintaan dibatasi 30 detik (`kRequestTimeout`).
- Gagal memuat chat: pesan dan tombol `Coba lagi`.
- Avatar user lain hanya dimuat bila URL berada di bucket `avatars` project ini; selain itu huruf awal. Alasan: database menerima URL https apa pun, sehingga user bisa memakai gambar untuk melacak IP pembaca chat.
- Badge belum dibaca: jumlah pesan orang lain yang lebih baru dari terakhir kali chat dibuka, disimpan di HP per akun (paket `shared_preferences`), ditampilkan maksimal `9+`. Pemakaian pertama tidak menampilkan badge: waktu pesan terbaru saat itu disimpan sebagai titik awal (waktu dari server).
- Versi app: konstanta di kode, dengan tes yang mencocokkannya dengan `version` di `pubspec.yaml`.

## Tes yang diharapkan
SQL: batas 3 detik dan 20 per menit, hapus lalu kirim tetap dibatasi, batas laporan, izin (tamu dan select laporan ditolak). Dijalankan di Postgres lokal dengan tiruan skema `auth` bila tersedia; bila tidak, dengan skrip cek di Supabase. Flutter (dengan repository tiruan): kirim, hapus, pesan masuk real-time, tanpa duplikat, pesan error batas, badge, filter URL avatar, tamu, ganti akun, form laporan.

## Diserahkan ke pelaksana
Nama berkas, susunan kode, gaya komponen, teks pesan error, versi paket. Perkiraan tugas: (1) migrasi 0009, (2) lapisan data chat, (3) layar Global Chat, (4) Beranda, (5) Lapor Kendala, (6) review akhir dan cek di HP.

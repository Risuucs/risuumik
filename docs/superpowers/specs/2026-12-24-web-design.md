# Desain Prompt 1: Web RisuuMik

- Pendekatan A (dipilih): render di server, disegarkan tiap 60 detik; client hanya untuk metrik live, Presence, form ulasan, dan tab. B (statis, data dari browser) ditolak: angka kosong saat dibuka.
- Tombol Download nonaktif "Segera Hadir" sampai rilis `is_latest` punya URL untuk arsitektur itu.
- Rate limit: tabel `private.rate_limits` (0008), IP di-HMAC. Ulasan 3 per jam. Unduhan dihitung maks 2 per jam per arsitektur; di atas itu tetap bisa unduh.
- Logo dan maskot: gambar baru dari user (menggantikan Sonic).
- Env: lihat `web/.env.example`. `SUPABASE_SECRET_KEY` hanya server.
- Belum ada: tombol salin URL ekstensi dan deep link (menunggu `sources.json`, Prompt 5), link komunitas, halaman privasi/DMCA, konfigurasi ESLint.
- Verifikasi: build belum dijalankan (tanpa akses npm).

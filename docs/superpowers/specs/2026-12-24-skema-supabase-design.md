# Desain Final Prompt 0: Skema Supabase RisuuMik

## Tujuan
Satu fondasi data yang aman untuk web (Prompt 1) dan app Flutter (Prompt 2-4).

## Di luar cakupan
Teman, Suka, Notifikasi. Rate limit API (dikerjakan di Prompt 1). Pembatas spam chat dan komentar (belum ada).

## Pendekatan
- A (dipilih): beberapa file migrasi bernomor plus skrip uji RLS. Mudah diperiksa; harus dijalankan berurutan.
- B: satu file besar. Sekali tempel; sulit diperiksa.

## Urutan menjalankan (SQL Editor)
0001 profil, 0002 perpustakaan, 0003 komunitas, 0004 exp, 0005 web, 0006 jadwal, 0007 storage, lalu `tests/uji_rls.sql`.
Tiap file migrasi dijalankan sekali.

## Akses
| Objek | Tamu (anon) | User login | Server (secret key) |
|---|---|---|---|
| profiles | baca | baca; ubah username, avatar_url, pet_name sendiri | penuh |
| user_favorites, reading_history | tidak | penuh, milik sendiri | penuh |
| chapter_comments | baca | baca; tulis dan hapus milik sendiri | penuh |
| global_messages | tidak | baca; tulis dan hapus milik sendiri | penuh |
| app_reviews | baca tanpa user_id | baca tanpa user_id | penuh |
| app_releases, app_metrics, comic_schedule_entries, public_app_stats | baca | baca | penuh / baca view |
| private.exp_events | tidak | tidak | lewat fungsi saja |
| increment_download_count() | tidak | tidak | jalankan |
| award_chapter_exp() | tidak | jalankan | tidak |
| Storage avatars | lihat lewat URL publik | kelola folder `<user_id>/` sendiri | penuh |

GRANT untuk `service_role` ditulis eksplisit karena opsi auto-expose dimatikan.

## Aturan EXP
10 EXP per chapter untuk user dan pet, sekali per chapter per sumber, jeda 60 detik, maksimal 50 chapter per hari WIB.
Level = EXP / 500 (dibulatkan ke bawah) + 1. `streak_days` naik bila hari sebelumnya juga membaca, selain itu kembali ke 1.
Disetujui 24 Des 2026; ubah konstanta di `0004_exp.sql`.

Aplikasi memanggil: `supabase.rpc('award_chapter_exp', params: {'p_source_id':..., 'p_comic_slug':..., 'p_chapter_slug':...})`.

## Batasan yang diterima
- Server tidak bisa membuktikan chapter benar-benar dibaca. User nakal bisa mengirim slug palsu, maksimal 500 EXP per hari.
- `pet_mood` belum diubah oleh fungsi apa pun.
- `streak_days` tidak turun sendiri saat user berhenti membaca; diperbarui pada chapter berikutnya.

## Presence "Sedang Membaca"
Channel `risuumik:active_readers` (tanpa SQL). App membuat UUID acak per sesi sebagai presence key dan mengirim `{"status":"reading"}` saja, tanpa `user_id`. Panggil `untrack()` saat keluar reader. Web hanya subscribe event `sync` dan menghitung jumlah key. Angka bersifat indikatif.

## Env
`NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, dan `SUPABASE_SECRET_KEY` (hanya server, tanpa awalan `NEXT_PUBLIC_`). Nama terakhir menggantikan `SUPABASE_SERVICE_ROLE_KEY` di Prompt 1.

## Status verifikasi
Sudah dijalankan di Supabase tanpa error (laporan user, 24 Des 2026).

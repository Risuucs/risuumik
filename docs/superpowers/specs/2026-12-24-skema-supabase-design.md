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
Sejak `0012_exp_gelar.sql`: 100 EXP per level, maksimal level 1000 (`level` dihitung trigger).
- Selesai bab: 20 EXP (pet ikut), sekali per bab per sumber, jeda 60 detik, maksimal 50 per hari WIB.
- Komentar: 5 EXP, jeda 30 detik, maksimal 10 berhadiah per hari WIB. Obrolan global tidak memberi EXP.
- Ulasan web lewat `submit_web_review`: 1.000 EXP sekali per akun.

Gelar `Developer` dari `profiles.is_developer` (hanya diubah lewat SQL Editor). Pet tetap naik tiap 500 EXP; `streak_days` tetap dihitung.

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

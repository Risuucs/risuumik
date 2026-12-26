# Desain: layar Riwayat

**Tujuan:** menampilkan bacaan yang sudah tersimpan di `reading_history` supaya bisa dilanjutkan.

**Tampilan:** satu baris per komik, terbaru di atas. Isi: sampul, judul, chapter terakhir, halaman terakhir. Ketuk untuk lanjut membaca. Tamu melihat "Belum ada riwayat".

**Bukan bagian ini:** hapus riwayat, Status Baca, migrasi database.

## Pendekatan
- **A (dipilih user):** ambil 200 catatan terbaru, gabungkan per komik di app. Database tidak berubah. Komik yang sangat lama tidak dibaca bisa tidak muncul.
- B: view di Supabase. Semua komik muncul, tetapi perlu migrasi baru.

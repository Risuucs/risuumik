# Layar Riwayat Implementation Plan

**Goal:** layar Riwayat menampilkan bacaan terakhir per komik.
**Spec:** `docs/superpowers/specs/2026-12-26-flutter-riwayat-design.md`
**Tech Stack:** Flutter, Riverpod, Supabase. Tes lewat GitHub Actions.

## Task 1
- `comic_repository.dart`: `HistoryEntry`, `history(userId)` (200 terbaru).
- `providers.dart`: `latestPerComic(rows)`, `historyProvider`.
- `history_screen.dart`: daftar, keadaan kosong, gagal + coba lagi.
- `reader_screen.dart`: invalidate `historyProvider` setelah progres tersimpan.
- Tes: `test/history/history_screen_test.dart` (gabung per komik, tamu kosong).

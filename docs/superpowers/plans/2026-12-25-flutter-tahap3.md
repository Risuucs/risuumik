# Flutter Tahap 3 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** User login bisa ngobrol di Global Chat real-time, melihat header akun dan pratinjau chat di Beranda, serta mengirim Lapor Kendala.

**Architecture:** App menulis langsung ke tabel; batas ditegakkan trigger (migrasi 0009). Satu `chatProvider` per userId dipakai Beranda dan layar chat, sehingga langganan Realtime hanya satu. Akses Supabase lewat antarmuka repository (tiruan di tes).

**Tech Stack:** Flutter 3.47.9, flutter_riverpod ^3.5.0, go_router ^18.2.1, supabase_flutter ^2.18.5; baru: `shared_preferences: ^2.5.0` (versi belum diverifikasi, CI yang memastikan).

**Spec:** `docs/superpowers/specs/2026-12-25-flutter-tahap3-design.md`

## Global Constraints

- Teks UI bahasa Indonesia, tema gelap, warna dari `AppColors`.
- Migrasi 0001-0008 tidak diubah. 0009 dijalankan user di SQL Editor sebelum APK baru dipakai.
- Chat: 1 pesan per 3 detik, maks 20 per 60 detik. Laporan: maks 3 per jam. Semua per akun.
- Hanya publishable key di app. Permintaan kirim dan hapus dibatasi `kRequestTimeout` (30 detik).
- Tidak ada Flutter di lingkungan pelaksana: tes Flutter hanya jalan di GitHub Actions setelah user push. Jangan klaim lulus sebelum workflow hijau.
- `flutter analyze` harus bersih (info juga gagal).
- Commit oleh user, penulis hanya `Risuucs`, tanpa `Co-Authored-By`.
- Satu tugas per sesi: berhenti, kirim `point.md`, tunggu "lanjut".

## Review Focus

1. Pesan masuk atau dihapus saat daftar masih dimuat: tidak hilang, tidak dobel, yang dihapus tidak muncul lagi (Task 2).
2. Dua kiriman serentak dari dua HP: hanya satu lolos. Tidak bisa diuji dalam satu sesi SQL; diperiksa di review (Task 6).
3. Emoji dan pesan berisi baris baru saja: panjang dihitung per rune, pesan kosong ditolak (Task 1, 3).
4. URL avatar berisi `..`, `%2e%2e`, atau host mirip: jatuh ke huruf awal (Task 2).
5. Ganti akun saat chat terbuka atau kirim masih berjalan: layar ditinggalkan, pesan akun lama tidak tampil (Task 3).

## Peta file

C = buat, M = ubah. Path `mobile/lib/` kecuali disebut lain.

- `supabase/migrations/0009_chat_laporan.sql` C, `supabase/tests/uji_tahap3.sql` C
- `features/chat/{chat_message,chat_repository,supabase_chat_repository,chat_controller,chat_read_store,chat_messages,chat_screen}.dart` C, `chat_avatar.dart` C
- `features/home/home_screen.dart` M, `widgets/{account_header,chat_preview}.dart` C
- `features/report/{bug_report_repository,supabase_bug_report_repository,report_screen}.dart` C
- `core/wib.dart`, `core/router.dart`, `main.dart`, `features/settings/settings_screen.dart`, `mobile/pubspec.yaml` M; `core/app_version.dart` C
- `mobile/test/`: `fakes.dart`, `wib_test.dart`, `navigation_test.dart` M; `chat_data_test.dart`, `chat_screen_test.dart`, `home_test.dart`, `report_test.dart` C

---

### Task 1: Migrasi 0009

**Files:** Create `supabase/migrations/0009_chat_laporan.sql`, `supabase/tests/uji_tahap3.sql`

**Interfaces — Produces:**
- Tabel `public.bug_reports(id uuid, user_id uuid null, category text, description text, app_version text, created_at timestamptz)`.
- Pesan error (errcode `P0001`): `chat_terlalu_cepat`, `chat_batas_menit`, `pesan_kosong`, `laporan_batas_jam`.

- [ ] **Step 1: Tulis `uji_tahap3.sql`** dengan pola `uji_rls.sql` (`begin; do $$ ... $$; rollback;`, user A dan B, `set local role`). Kasus:

| Aksi | Hasil wajib |
|---|---|
| A kirim 2 pesan berurutan | kedua: `chat_terlalu_cepat` |
| A hapus pesannya, kirim lagi | tetap `chat_terlalu_cepat` |
| mundurkan `private.send_events` 4 dtk, kirim | lolos |
| 20 catatan chat berumur 5-59 dtk, kirim | `chat_batas_menit` |
| isi `E' \n\t '` | `pesan_kosong` |
| A lapor 4 kali | ke-4: `laporan_batas_jam` |
| deskripsi `'   pendek   '`; kategori `'x'` | `check_violation` |
| A select/update/delete `bug_reports`; isi `id` atau `created_at`; lapor atas nama B | `insufficient_privilege` |
| `anon` select/insert `bug_reports` | `insufficient_privilege` |
| hapus user A dari `auth.users` | laporan tetap ada, `user_id` null |

Akhiri dengan `raise notice 'SEMUA UJI LULUS';`.

- [ ] **Step 2: Tulis migrasi.**
  - `private.send_events(id bigint identity, user_id uuid not null references public.profiles on delete cascade, kind text check (kind in ('chat','laporan')), created_at timestamptz not null default clock_timestamp())`, index `(user_id, kind, created_at desc)`, RLS aktif, `revoke all` dari `public, anon, authenticated`.
  - `bug_reports`: `user_id references public.profiles on delete set null`; `category in ('bug','akun','chat','lainnya')`; `length(btrim(description, E' \t\r\n')) between 10 and 1000`; `length(app_version) <= 20`. RLS aktif; `revoke all` dari `anon, authenticated`; `grant insert (user_id, category, description, app_version) to authenticated`; `grant select, insert, update, delete to service_role`; policy insert `(select auth.uid()) = user_id`.
  - `private.limit_send()` trigger `security definer set search_path = ''`, `before insert` di `global_messages` dan `bug_reports`, jenis lewat `tg_argv[0]`. Urutan: untuk chat, tolak `new.content !~ '[^[:space:]]'`; `pg_advisory_xact_lock(hashtextextended(new.user_id::text || tg_argv[0], 0))`; hapus catatan user itu yang berumur > 1 hari; cek batas memakai `clock_timestamp()`; catat.

- [ ] **Step 3: User menjalankan** 0009, lalu `uji_tahap3.sql`, lalu `uji_rls.sql` di SQL Editor. Lulus: ketiganya tanpa error.
- [ ] **Step 4: Commit** `git add supabase` → `feat(db): pembatas chat dan lapor kendala`

---

### Task 2: Lapisan data chat

**Files:** Create `features/chat/{chat_message,chat_repository,supabase_chat_repository,chat_controller,chat_read_store,chat_messages}.dart`, `mobile/test/chat_data_test.dart`; Modify `main.dart`, `core/wib.dart`, `mobile/pubspec.yaml`, `test/{fakes,wib_test}.dart`

**Interfaces — Produces:**

```dart
class ChatAuthor { String username; String? avatarUrl; String get initial; }
class ChatMessage {
  String id, userId, content; DateTime createdAt; /* UTC */ ChatAuthor author;
  factory ChatMessage.fromMap(Map<String, dynamic> map); // relasi di map['profiles']
}
sealed class ChatEvent {}
class ChatInserted extends ChatEvent { String id; }
class ChatDeleted extends ChatEvent { String id; }
class ChatResynced extends ChatEvent {}

abstract class ChatRepository {
  Future<List<ChatMessage>> fetchRecent();      // 50 terakhir, lama -> baru
  Future<ChatMessage?> fetchById(String id);
  Stream<ChatEvent> events();
  Future<void> send(String userId, String content); // insert tanpa .select()
  Future<void> delete(String id);
}
abstract class ChatReadStore {
  Future<DateTime?> lastRead(String userId);
  Future<void> setLastRead(String userId, DateTime value);
}
String? safeAvatarUrl(String? url, String supabaseUrl);
String? validateChat(String? value);          // trim, 1-500 rune
String chatErrorMessage(Object error);        // selain kode chat: authMessage
String formatChatTime(DateTime createdAt, DateTime now); // '14:05' atau '24 Des 14:05' (WIB)

final chatRepositoryProvider, chatReadStoreProvider; // di-override
final supabaseUrlProvider;                           // di-override
final chatProvider; // AsyncNotifierProvider.autoDispose.family<ChatController, List<ChatMessage>, String userId>
  // ChatController: Future<void> reload(); send(String); delete(String id)
final unreadProvider; // family userId -> int
Future<void> markChatRead(Ref/WidgetRef ref, String userId);
```

Pesan error: `chat_terlalu_cepat` → `Terlalu cepat. Tunggu 3 detik.`; `chat_batas_menit` → `Maksimal 20 pesan per menit.`; `pesan_kosong` → `Pesan tidak boleh kosong.`

- [ ] **Step 1: Tambah `FakeChatRepository` (stream event manual, `fetchGate`, `sendError`, catatan panggilan) dan `FakeChatReadStore` di `fakes.dart`; override di `buildTestApp`.**
- [ ] **Step 2: Tulis tes** di `chat_data_test.dart`:
  - `event saat muat awal tidak hilang dan tidak dobel`: tahan `fetchGate`, kirim `ChatInserted('m2')` dua kali; hasil id `['m1','m2']`.
  - `hapus saat muat tidak hidup lagi`: `ChatDeleted('m1')` sebelum gate dibuka; hasil kosong.
  - `resync memuat ulang`; `resync gagal mempertahankan data`.
  - `daftar dibatasi 50`.
  - `badge`: tanpa catatan → 0 dan titik awal = `createdAt` terbaru; chat kosong → titik awal epoch; pesan sendiri tidak dihitung; 12 pesan baru → 12 (UI menampilkan `9+`).
  - `safeAvatarUrl`: URL `<base>/storage/v1/object/public/avatars/u1/avatar.jpg?v=1` diterima; `http://`, host `<base>.evil.com`, bucket lain, `avatars/../x/a.jpg`, `avatars/%2e%2e/x` → null.
  - `validateChat`: `'\n\t '` ditolak; 500 emoji diterima; 501 ditolak.
  - `chatErrorMessage` untuk `PostgrestException(message: 'chat_batas_menit')`.
  - `wib_test`: 23:59 vs 00:01 WIB beda hari → bertanggal.
- [ ] **Step 3: Implementasi.** Controller berlangganan `events()` **sebelum** `fetchRecent()`, gabung berdasarkan `id`, simpan set id terhapus, urut `createdAt`. `ref.onDispose` membatalkan langganan; `AppLifecycleListener(onResume:)` memanggil `reload()`. `send` yang sukses juga memanggil `reload()`. Repository Supabase: `select('id, user_id, content, created_at, profiles(username, avatar_url)')`; kanal `onPostgresChanges` tabel `global_messages`; status `subscribed` mengirim `ChatResynced`. Store memakai `SharedPreferencesAsync`, kunci `chat_read_<userId>`.
- [ ] **Step 4: Commit** `git add mobile` → `feat(mobile): data Global Chat`. Lulus: workflow hijau.

---

### Task 3: Layar Global Chat

**Files:** Create `features/chat/{chat_screen,chat_avatar}.dart`, `test/chat_screen_test.dart`; Modify `core/router.dart` (`/chat`, di luar shell)

**Interfaces:** Consumes Task 2. Produces `ChatScreen()`, `ChatAvatar({required ChatAuthor author, double size})`. Key: `chat-input`, `chat-kirim`, `pesan-<id>`.

- [ ] **Step 1: Tulis tes:** kirim → `sendCalls == [('u1','halo')]` (ter-trim) dan kolom kosong; `sendError` → teks tetap, pesan Indonesia, tombol aktif; tekan lama pesan sendiri → `Hapus` → hilang; pesan orang lain tanpa menu; event masuk tampil sekali; gagal muat → `Coba lagi` berhasil; keluar akun saat layar terbuka → tab Profil, isi pesan tidak tampil; ganti akun saat kirim tertahan → tanpa exception.
- [ ] **Step 2: Implementasi.** `leaveOnAccountChange`; `ListView` `reverse: true`; pesan sendiri di kanan; konfirmasi `Hapus pesan ini?`; tombol nonaktif selama kirim; cek `mounted`; `markChatRead` tiap daftar berubah. Kosong: `Belum ada pesan. Mulai obrolan.` Avatar hanya lewat `safeAvatarUrl`.
- [ ] **Step 3: Commit** `feat(mobile): layar Global Chat`. Lulus: workflow hijau.

---

### Task 4: Beranda

**Files:** Modify `features/home/home_screen.dart`, `test/navigation_test.dart`; Create `features/home/widgets/{account_header,chat_preview}.dart`, `test/home_test.dart`

**Interfaces:** Consumes `profileProvider`, `chatProvider`, `unreadProvider`, `ChatAvatar`, rute `/chat`. Key: `baris-chat`, `ajakan-masuk`, `badge-chat`.

- [ ] **Step 1: Tulis tes:** login → `risuu`, `Lvl. 1`, `0 / 500`, pratinjau pesan terbaru; badge `9+` untuk 12 pesan; ketuk baris → Global Chat → kembali, badge hilang; tanpa pesan → `Belum ada pesan. Mulai obrolan.`; tamu → `ajakan-masuk` menuju Masuk dan `fetchCalls == 0`; ganti akun → pratinjau akun lama hilang. `Belum ada komik` tetap ada di semua keadaan.
- [ ] **Step 2: Implementasi.** Profil atau chat gagal dimuat hanya mengganti bagiannya sendiri dengan `Coba lagi`. Pratinjau satu baris (`maxLines: 1`, baris baru jadi spasi).
- [ ] **Step 3: Commit** `feat(mobile): Beranda dengan pratinjau chat`. Lulus: workflow hijau.

---

### Task 5: Lapor Kendala

**Files:** Create `features/report/{bug_report_repository,supabase_bug_report_repository,report_screen}.dart`, `core/app_version.dart`, `test/report_test.dart`; Modify `core/router.dart`, `features/settings/settings_screen.dart`, `main.dart`, `test/fakes.dart`

**Interfaces — Produces:**

```dart
const kAppVersion = '0.1.0+1';
abstract class BugReportRepository {
  Future<void> send({required String userId, required String category,
      required String description, required String appVersion});
}
String? validateReport(String? value); // trim, 10-1000 rune
```

Rute `/pengaturan/lapor`. Key: `lapor-kategori`, `lapor-deskripsi`, `lapor-kirim`.

- [ ] **Step 1: Tulis tes:** `kAppVersion` sama dengan baris `version:` di `pubspec.yaml`; default kategori `bug`; 9 karakter ditolak; sukses → data ter-trim terkirim, kembali ke Pengaturan, `Laporan terkirim. Terima kasih.`; `laporan_batas_jam` → `Maksimal 3 laporan per jam. Coba lagi nanti.`, teks tetap; ganti akun → layar ditinggalkan.
- [ ] **Step 2: Implementasi.** Insert tanpa `.select()` (klien tidak boleh membaca). Tombol nonaktif selama kirim.
- [ ] **Step 3: Commit** `feat(mobile): Lapor Kendala`. Lulus: workflow hijau.

---

### Task 6: Review akhir dan cek di HP

- [ ] **Step 1:** Reviewer terpisah memeriksa seluruh perubahan terhadap desain, termasuk anti-tujuan dan Review Focus no. 2.
- [ ] **Step 2:** Perbaiki temuan, commit `fix(mobile): temuan review Tahap 3`.
- [ ] **Step 3: Cek user di dua HP (atau HP + SQL Editor):** pesan muncul dan terhapus tanpa muat ulang; kirim cepat ditolak; matikan internet lalu nyalakan, pesan yang terlewat muncul; lapor muncul di Table Editor; tamu tidak melihat chat.

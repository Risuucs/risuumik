# Flutter Tahap 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** User yang sudah masuk melihat layar Profil kaya, bisa mengganti nama pet, username, dan foto profil, serta keluar lewat Pengaturan.

**Architecture:** Lanjutan Tahap 1: folder per fitur di `mobile/lib`, akses Supabase hanya lewat antarmuka repository (tiruan di tes), Riverpod, `go_router`. Rute baru berada di luar shell. Data statistik baca sementara berasal dari repository placeholder yang mengembalikan `0`.

**Tech Stack:** Flutter 3.47.9, flutter_riverpod ^3.5.0, go_router ^18.2.1, supabase_flutter ^2.18.5; baru: `image_picker`, `image` (Dart murni). Versi dua paket baru dipilih pelaksana; pub.dev tidak bisa diakses dari lingkungan pelaksana, jadi hanya CI yang memastikan versinya cocok.

**Spec:** `docs/superpowers/specs/2026-12-25-flutter-tahap2-design.md`

## Global Constraints

- Teks UI bahasa Indonesia, hanya tema gelap, warna dari `AppColors` (`lib/core/theme.dart`).
- Klien hanya boleh menulis `username`, `avatar_url`, `pet_name` di `profiles`. Dilarang menulis `exp`, `level`, `pet_level`, `pet_exp`, `pet_mood`. Tanpa migrasi SQL baru.
- Bucket `avatars`: publik, maks 2 MB, jpeg/png/webp, path `<user_id>/<nama_file>`.
- 500 EXP per level (`c_per_level` di server). Nama pet 1-20 karakter, username 1-30 karakter, keduanya di-trim.
- Hanya publishable key di app. Tidak ada Flutter SDK di lingkungan pelaksana: langkah "jalankan tes" terjadi di GitHub Actions; jangan klaim tes lulus sebelum workflow hijau.
- Commit dilakukan user. Penulis hanya `Risuucs`, tanpa `Co-Authored-By`. Workflow tidak boleh commit.
- Satu tugas per sesi. Setelah tiap tugas: berhenti, kirim `point.md` terbaru, tunggu user bilang "lanjut".
- Kode lint: `flutter analyze` harus bersih (info juga gagal). Hindari `(_, __)` pada callback; pakai nama parameter.

## Review Focus

1. Foto sangat besar, berformat tak didukung (HEIC), rusak, atau berorientasi EXIF: hasil tegak dan persegi, atau pesan jelas; tidak crash (Task 4).
2. Foto diganti dua kali: tampil foto terbaru, bukan cache; URL tersimpan memuat penanda versi yang berbeda (Task 4).
3. Username atau nama pet berisi emoji: panjang dihitung per karakter, bukan per unit UTF-16, sama seperti `length()` Postgres (Task 3 dan 4).
4. Simpan gagal (tanpa internet, ditolak server): pesan Indonesia, nilai lama tetap, tombol aktif lagi (Task 3 dan 4).
5. User keluar atau berganti akun saat berada di Kelola Pet atau Kelola Profil: kembali ke Profil tamu, tanpa crash dan tanpa data akun lama (Task 3 dan 4).

## Peta file

`mobile/lib/` (C = buat, M = ubah):
- `core/wib.dart` M: `formatJoined`, `accountAge`.
- `core/clock.dart` C: `nowProvider` (bisa di-override di tes).
- `features/profile/profile.dart` M: model lengkap, `kExpPerLevel`.
- `features/profile/profile_repository.dart` M, `supabase_profile_repository.dart` M: tulis username, nama pet, avatar.
- `features/profile/reading_stats.dart` C: model, antarmuka, placeholder.
- `features/profile/profile_screen.dart` M; `widgets/{profile_header,account_time_cards,stats_cards,pet_summary_card}.dart` C.
- `features/settings/settings_screen.dart` C.
- `features/pet/{pet_screen,pet_validators}.dart` C.
- `features/profile/{edit_profile_screen,avatar_image,avatar_picker,avatar_repository}.dart` C.
- `features/auth/providers.dart` M, `auth_validators.dart` M (hitung per karakter), `core/router.dart` M, `main.dart` M.

`mobile/test/`: `fakes.dart` M, `wib_test.dart` M, `profile_model_test.dart` C, `profile_test.dart` M, `auth_form_test.dart` M, `pet_test.dart` C, `edit_profile_test.dart` C, `avatar_image_test.dart` C.

---

### Task 1: Lapisan data

**Files:**
- Modify: `mobile/lib/features/profile/{profile,profile_repository,supabase_profile_repository}.dart`, `mobile/lib/core/wib.dart`, `mobile/lib/features/auth/providers.dart`, `mobile/test/fakes.dart`, `mobile/test/wib_test.dart`
- Create: `mobile/lib/features/profile/reading_stats.dart`, `mobile/test/profile_model_test.dart`

**Interfaces:**
- Consumes: `Profile`, `ProfileRepository`, `profileRepositoryProvider` dari Tahap 1.
- Produces:

```dart
const kExpPerLevel = 500;
class Profile {
  // username, tagCode, avatarUrl (String?), exp, level, streakDays,
  // petName, petLevel, petExp (int), createdAt (DateTime)
  factory Profile.fromMap(Map<String, dynamic> map); // created_at: ISO string -> DateTime utc
  int get expInLevel;     // exp % kExpPerLevel
  int get petExpInLevel;  // petExp % kExpPerLevel
  String get initial;     // sudah ada
  Profile copyWith({String? username, String? petName, String? avatarUrl});
}
abstract class ProfileRepository {
  Future<Profile> fetch(String userId);
  Future<void> updateUsername(String userId, String username);
  Future<void> updatePetName(String userId, String petName);
  Future<void> updateAvatarUrl(String userId, String url);
}
class ReadingStats { const ReadingStats({required int chapters, required int comics, required int minutes}); }
abstract class ReadingStatsRepository { Future<ReadingStats> fetch(String userId); }
class PlaceholderReadingStatsRepository implements ReadingStatsRepository { const PlaceholderReadingStatsRepository(); } // selalu 0,0,0
final readingStatsRepositoryProvider = Provider<ReadingStatsRepository>;
final readingStatsProvider = FutureProvider.autoDispose.family<ReadingStats, String>;
String formatJoined(DateTime createdAt);                 // '25 Des 2026', tanggal WIB
String accountAge(DateTime createdAt, DateTime now);     // '0 hr' | 'N hr' | 'N bln N hr'
```

- [ ] **Step 1: Tes gagal** di `wib_test.dart`: `formatJoined(DateTime.utc(2026,12,24,17,30))` = `'25 Des 2026'` (sudah hari berikutnya di WIB); `accountAge(DateTime.utc(2026,12,24,17,30), DateTime.utc(2026,12,25,3))` = `'0 hr'`; created `2026-12-15` now `2026-12-25` = `'10 hr'`; created `2026-08-15` now `2026-12-25` = `'4 bln 10 hr'`; created `2026-01-31` now `2026-03-01` = `'1 bln 1 hr'` (jangkar bulan dijepit ke akhir bulan: 31 Jan + 1 bln = 28 Feb). Singkatan bulan: Jan Feb Mar Apr Mei Jun Jul Agu Sep Okt Nov Des.
- [ ] **Step 2: Tes gagal** di `profile_model_test.dart`: `fromMap` membaca semua kolom (`avatar_url` null diterima); `expInLevel` untuk exp 0, 499, 500, 1463 = 0, 499, 0, 463; `petExpInLevel` sama; `copyWith` hanya mengubah field yang diberi.
- [ ] **Step 3: Jalankan tes, harus gagal.** Run: lewat workflow `Android debug APK` (manual). Expected: `flutter test` gagal pada tes baru.
- [ ] **Step 4: Implementasi** semua antarmuka di atas. `supabase_profile_repository.dart`: `fetch` memilih `username, tag_code, avatar_url, exp, level, streak_days, pet_name, pet_level, pet_exp, created_at`; tiap `update*` memakai `.update({...}).eq('id', userId)` pada satu kolom. Hitungan tanggal memakai pola `todayWib` yang sudah ada.
- [ ] **Step 5: Perbarui tiruan.** `fakes.dart`: `profilA` dan `profilB` memakai field baru (`createdAt` tetap, mis. `DateTime.utc(2026, 12, 24, 17, 30)`); `FakeProfileRepository` mengimplementasikan tiga `update*` dengan `copyWith` ke `profiles`, mencatat panggilan, dan melempar `updateError` bila diisi. Tes Tahap 1 yang memakai `Profile(...)` ikut disesuaikan.
- [ ] **Step 6: Verifikasi.** Run workflow. Expected: analyze dan semua tes hijau (tes Tahap 1 tetap lulus).
- [ ] **Step 7: Serahkan ke user untuk commit** `feat(mobile): data profil lengkap dan helper tanggal`. Kirim `point.md`.

### Task 2: Layar Profil (login) dan Pengaturan

**Files:**
- Create: `mobile/lib/core/clock.dart`, `mobile/lib/features/profile/widgets/{profile_header,account_time_cards,stats_cards,pet_summary_card}.dart`, `mobile/lib/features/settings/settings_screen.dart`
- Modify: `mobile/lib/features/profile/profile_screen.dart`, `mobile/lib/core/router.dart`, `mobile/test/profile_test.dart`, `mobile/test/auth_form_test.dart`, `mobile/test/fakes.dart`

**Interfaces:**
- Consumes: Task 1 (`Profile`, `readingStatsProvider`, `formatJoined`, `accountAge`).
- Produces: `final nowProvider = Provider<DateTime>((ref) => DateTime.now())`; rute `/pengaturan` (`SettingsScreen`); rute `/profil/kelola` dan `/profil/pet` terdaftar dengan layar sementara `Segera hadir` (diganti Task 3 dan 4); `Key('pengaturan')` pada ikon pengaturan; `Key('kelola-profil')` pada tombol Kelola Profil; `Key('kartu-pet')` pada kartu Pet. `buildTestApp` menerima `now` opsional dan meng-override `nowProvider`.

- [ ] **Step 1: Tes gagal** di `profile_test.dart` (login, `now` = `2026-12-25 03:00 UTC`, profil dengan `createdAt` = `2026-12-24 17:30 UTC`): tampil huruf awal `R`, `risuu`, `#4177353`, `Lvl. 1`, `EXP 0 / 500`, chip `1 hari`, `Bergabung` + `25 Des 2026`, `Umur Akun` + `0 hr`, judul `STATISTIK`, tiga kartu `Bab Dibaca`, `Komik Dibaca`, `Menit Baca` masing-masing `0`, kartu Pet berisi `Risuu` dan `Lvl. 1`; tidak ada `Teman` dan `Suka`; tidak ada `Keluar` di layar utama. Profil dengan `avatarUrl` berisi URL: layar tetap tampil tanpa exception (`tester.takeException()` null, jatuh ke huruf awal). Keadaan gagal memuat tetap menampilkan `Gagal memuat profil.`, `Coba lagi`, `Keluar` seperti Tahap 1.
- [ ] **Step 2: Tes gagal** Pengaturan: ketuk `Key('pengaturan')` membuka layar dengan `Keluar`; ketuk `Keluar` kembali ke Profil tamu. Perbarui tes Tahap 1 yang mengandalkan `Keluar` di layar utama (`ganti akun`, `keluar tanpa internet`) agar lewat Pengaturan, dan tes sukses Masuk/Daftar di `auth_form_test.dart` agar menunggu `risuu` (bukan `Keluar`). Teks `Level 1` Tahap 1 menjadi `Lvl. 1`.
- [ ] **Step 3: Jalankan tes, harus gagal.** Run: workflow manual. Expected: tes baru gagal.
- [ ] **Step 4: Implementasi.** `profile_screen.dart` memecah tampilan login ke empat widget di `widgets/`; avatar memakai `Image.network` dengan `errorBuilder` ke huruf awal; statistik dari `readingStatsProvider(userId)`; ketuk Kelola Profil dan kartu Pet memakai `context.push`. Bilah EXP memakai `profile.expInLevel / kExpPerLevel`.
- [ ] **Step 5: Verifikasi.** Run workflow. Expected: hijau.
- [ ] **Step 6: Serahkan ke user untuk commit** `feat(mobile): layar Profil dan Pengaturan`. Kirim `point.md`.

### Task 3: Kelola Pet

**Files:**
- Create: `mobile/lib/features/pet/{pet_screen,pet_validators}.dart`, `mobile/test/pet_test.dart`
- Modify: `mobile/lib/core/router.dart` (`/profil/pet` -> `PetScreen`)

**Interfaces:**
- Consumes: Task 1 (`ProfileRepository.updatePetName`, `Profile.petExpInLevel`), Task 2 (rute, `nowProvider` tidak perlu).
- Produces: `String? validatePetName(String? value)` mengembalikan `'Nama pet wajib 1-20 karakter.'` (hitung `runes.length` setelah `trim()`); `Key('ubah-nama-pet')`, `Key('pet-name')` (field di dialog), `Key('simpan-nama-pet')`.

- [ ] **Step 1: Tes gagal** `pet_test.dart` (buka lewat kartu Pet): tampil `Risuu`, `Lvl. 1`, `EXP 0 / 500`, `Suasana: senang`, dan teks `Risuu tumbuh saat kamu selesai membaca chapter. Mulai baca untuk menambah EXP-nya.`. Profil dengan `petExp 520`, `petLevel 2`: `Lvl. 2`, `EXP 20 / 500`.
- [ ] **Step 2: Tes gagal** ganti nama: kosong, 21 karakter, dan hanya spasi ditolak dengan pesan validator; 20 emoji diterima dan 21 ditolak; `'  Mochi  '` memanggil `updatePetName(userId, 'Mochi')` dan layar menampilkan `Mochi`; tombol simpan `onPressed == null` selama menunggu `gate`; `updateError` menampilkan `Terjadi kesalahan. Coba lagi.` (atau pesan jaringan untuk error jaringan), nama lama tetap, tombol aktif lagi. Bila `userIdProvider` menjadi null saat di layar ini (Keluar lewat tiruan), layar kembali ke Profil tamu tanpa exception.
- [ ] **Step 3: Jalankan tes, harus gagal.** Run: workflow manual. Expected: tes baru gagal.
- [ ] **Step 4: Implementasi** layar sesuai desain (maskot dari `assets/images/risuumik_logo.jpg` dipotong bulat; tanpa aset baru). Setelah simpan sukses: `ref.invalidate(profileProvider(userId))`. Pesan error lewat `authMessage` (sudah memetakan jaringan dan umum).
- [ ] **Step 5: Verifikasi.** Run workflow. Expected: hijau.
- [ ] **Step 6: Serahkan ke user untuk commit** `feat(mobile): Kelola Pet`. Kirim `point.md`.

### Task 4: Kelola Profil dan foto

**Files:**
- Modify: `mobile/pubspec.yaml` (tambah `image_picker`, `image`), `mobile/lib/core/router.dart` (`/profil/kelola`), `mobile/lib/features/auth/auth_validators.dart` (`validateUsername` hitung `runes.length`), `mobile/lib/main.dart` (override dua provider baru), `mobile/test/fakes.dart`
- Create: `mobile/lib/features/profile/{edit_profile_screen,avatar_image,avatar_picker,avatar_repository}.dart`, `mobile/test/{edit_profile_test,avatar_image_test}.dart`

**Interfaces:**
- Consumes: Task 1 (`updateUsername`, `updateAvatarUrl`), Task 2 (rute).
- Produces:

```dart
class AvatarFormatException implements Exception {}
Uint8List prepareAvatar(Uint8List source);   // potong persegi tengah, hormati orientasi EXIF, 512x512 JPEG q~85; lempar AvatarFormatException bila tak terbaca
abstract class AvatarPicker { Future<Uint8List?> pick(); }      // null = dibatalkan
class ImagePickerAvatarPicker implements AvatarPicker {}
abstract class AvatarRepository { Future<String> upload(String userId, Uint8List jpeg); } // kembalikan URL publik berversi
class SupabaseAvatarRepository implements AvatarRepository {}   // uploadBinary '<userId>/avatar.jpg', upsert, contentType image/jpeg
String versionedUrl(String publicUrl, DateTime now);            // publicUrl + '?v=<ms epoch>'
final avatarPickerProvider = Provider<AvatarPicker>;            // override di main dan tes
final avatarRepositoryProvider = Provider<AvatarRepository>;    // idem
```

Tiruan di `fakes.dart`: `FakeAvatarPicker` (bytes atau null), `FakeAvatarRepository` (mencatat panggilan, mengembalikan URL berversi, `error` opsional).

- [ ] **Step 1: Tes gagal** `avatar_image_test.dart`: PNG 300x100 yang dibuat di tes -> hasil terbaca sebagai 512x512, diawali byte `FF D8`, ukuran di bawah 2 MB; gambar 4000x3000 juga 512x512; bytes acak melempar `AvatarFormatException`. `versionedUrl` memuat `?v=` dan dua `now` berbeda menghasilkan URL berbeda.
- [ ] **Step 2: Tes gagal** `edit_profile_test.dart` (buka lewat Kelola Profil): username kosong, 31 karakter, dan hanya spasi ditolak dengan `Username wajib 1-30 karakter.`; 30 emoji diterima, 31 ditolak; `'  Budi  '` memanggil `updateUsername(userId, 'Budi')` dan Profil menampilkan `Budi`; tombol simpan nonaktif selama `gate`; `updateError` menampilkan pesan dan nilai lama tetap. Foto: picker mengembalikan PNG -> `FakeAvatarRepository.upload` menerima JPEG (diawali `FF D8`) untuk `u1`, lalu `updateAvatarUrl('u1', <url berversi>)` dipanggil; picker mengembalikan `null` -> tidak ada panggilan; picker mengembalikan bytes acak -> tampil `Format foto tidak didukung. Pakai JPG, PNG, atau WebP.` dan tidak ada unggah; `FakeAvatarRepository.error` -> pesan jaringan atau umum. Keluar saat di layar ini kembali ke Profil tamu tanpa exception.
- [ ] **Step 3: Jalankan tes, harus gagal.** Run: workflow manual. Expected: tes baru gagal (paket belum ada).
- [ ] **Step 4: Implementasi.** `prepareAvatar` memakai `package:image` (decode, `bakeOrientation`, potong persegi tengah, ubah ukuran 512, `encodeJpg`), dijalankan lewat `compute` dari layar. `ImagePickerAvatarPicker` memakai `ImagePicker.pickImage(source: gallery, maxWidth: 2048, maxHeight: 2048)`. Tidak ada edit `AndroidManifest.xml`. Hasil siap > 2 MB (tak mungkin pada 512x512, tetap dijaga) dilaporkan sebagai `Foto terlalu besar.` dan tidak diunggah. Setelah sukses: `ref.invalidate(profileProvider(userId))`. `validateUsername` pada Daftar ikut berubah ke hitungan per karakter; tes Daftar Tahap 1 tetap lulus.
- [ ] **Step 5: Verifikasi.** Run workflow. Expected: hijau; bila paket baru tak cocok versi, perbaiki dari log.
- [ ] **Step 6: Serahkan ke user untuk commit** `feat(mobile): Kelola Profil dan foto`. Kirim `point.md`.

### Task 5: Review akhir dan verifikasi di HP

**Files:** tidak ada baru; perbaikan hasil review.

- [ ] **Step 1: Review.** Satu reviewer terpisah memeriksa seluruh perubahan Tahap 2 terhadap spec dan Review Focus di atas, hanya baca, tanpa Flutter: cari berkas mati, impor tak terpakai, API paket yang meragukan, tes yang bisa menggantung, dan kebocoran kunci. Perbaiki temuan.
- [ ] **Step 2: Workflow hijau.** User commit dan push; tunggu `Android debug APK` hijau. Bila merah, user mengirim log; perbaiki sebelum menyatakan selesai.
- [ ] **Step 3: Cek di HP** (uninstall APK lama dulu, lalu pasang `risuumik-debug-apk`; login ulang): layar Profil menampilkan semua bagian sesuai desain; ganti nama pet tersimpan dan bertahan setelah app ditutup; ganti username; ganti foto dengan foto besar dari galeri lalu ganti lagi (foto baru tampil); Keluar lewat Pengaturan. Di Supabase: kolom `username`, `pet_name`, `avatar_url` di `profiles` berubah; file `avatars/<user_id>/avatar.jpg` ada.
- [ ] **Step 4: Daftar kontributor** repo tetap hanya `Risuucs`. Kirim `point.md` penutup Tahap 2.

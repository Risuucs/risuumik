# Prompt 3: Mesin Sumber Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** App bisa mengambil komik dari MangaDex dan dari sumber yang dimuat user lewat JSON, dengan DoH, pencarian lintas sumber, dan layar uji.

**Architecture:** Semua lalu lintas sumber lewat satu `SourceHttp` (DoH, penjaga alamat internal, deteksi tantangan). Adapter hanya menerjemahkan respons menjadi model. `SourceManagerService` menggabungkan adapter; UI hanya bicara ke service dan kontrak.

**Tech Stack:** Flutter 3.47.9, flutter_riverpod ^3.5.0, go_router ^18.2.1; baru: `dio`, `html`, `url_launcher`, `file_picker`, `path_provider` (versi belum diverifikasi, CI yang memastikan).

**Spec:** `docs/superpowers/specs/2026-12-25-flutter-prompt3-design.md`

## Global Constraints

- Teks UI bahasa Indonesia, tema gelap `AppColors`.
- Kode, tes, fixture, contoh: tidak memuat nama, domain, atau selektor situs nyata selain MangaDex; pakai `example.test` / `komik.example`.
- Tidak membypass CAPTCHA, tantangan, login, atau paywall. `onBadCertificate` tidak pernah dipakai.
- Hanya https. Config user tidak pernah dikirim ke Supabase. Tidak ada pemuatan atau penyimpanan config tanpa tombol ditekan user.
- Batas config: 64 KB, mirror 1-5, selektor maks 200, regex maks 200 karakter pada teks maks 2.000, di isolate yang bisa dihentikan.
- Waktu: DoH 5 detik, tiap sumber saat cari 15 detik, ambil config 10 detik; cache DNS 30 detik-10 menit.
- MangaDex: User-Agent `RisuuMik/$kAppVersion`, sekitar 5 permintaan/detik, `offset + limit <= 10000`, tanpa header `Via`, rating `safe` dan `suggestive`, bahasa `id` dan `en`.
- `flutter analyze` bersih (info juga gagal). Tidak ada Flutter di pelaksana: tes hanya jalan di GitHub Actions setelah user push; jangan klaim lulus sebelum hijau.
- Commit oleh user, penulis `Risuucs`, tanpa `Co-Authored-By`. Satu tugas per sesi: berhenti, kirim `point.md` dan zip, tunggu "lanjut".

## Review Focus

1. Host publik yang resolve atau redirect ke alamat privat/loopback: ditolak (Task 2).
2. Kartu HTML tanpa judul atau slug: kartu dilewati, sisanya tampil; halaman berisi tapi nol kartu: error parse, bukan "kosong" (Task 4).
3. Nomor chapter `10.5`, `10,5`, atau tidak ada: urutan tetap masuk akal, tidak crash (Task 3, 4).
4. Deep link dengan `url` non-https, kosong, atau datang saat layar impor sudah terbuka: ditolak atau mengisi kolom saja, tanpa mengambil (Task 6).
5. Berkas config tersimpan rusak: dilewati, app dan sumber lain tetap jalan (Task 6).

## Peta file

Path `mobile/lib/sources/` kecuali disebut lain. Tes di `mobile/test/sources/`.

- `models.dart`, `source_adapter.dart`, `source_error.dart`, `config/source_config.dart`
- `net/{address_guard,doh_resolver,source_http,challenge}.dart`, `ui/source_image.dart`
- `adapters/{mangadex_adapter,configurable_html_adapter,value_picker}.dart`
- `source_manager.dart`, `title_match.dart`
- `config/{source_store,config_importer}.dart`, `providers.dart`, `ui/{source_settings_screen,import_screen,source_test_screen}.dart`

---

### Task 1: Model, kontrak, skema config

**Files:** Create `models.dart`, `source_adapter.dart`, `source_error.dart`, `config/source_config.dart`, `test/sources/source_config_test.dart`, `docs/sources-schema.md`, `docs/sources-example.json`

**Interfaces — Produces:**

```dart
enum ContentType { comic, novel }
class ComicSummary { String sourceId, slug, title; Uri? cover; String? latestChapter; }
class ComicDetail { String sourceId, slug, title; Uri? cover; String description, status; List<String> genres; }
class ComicChapter { String slug, title; double? number; DateTime? date; String? language, scanlationGroup; }
class ComicPage { int index; Uri url; Map<String, String> headers; }
class ComicList { List<ComicSummary> items; bool hasNext; }

abstract class ComicSourceAdapter {
  String get id; String get name; String get language; Uri get baseUrl; Uri? get iconUrl;
  bool get supportsLatest; bool get supportsSchedule; ContentType get contentType;
  Future<ComicList> getLatestUpdates({int page = 1});
  Future<ComicList> getPopular({int page = 1});
  Future<ComicList> searchComics(String query, {int page = 1});
  Future<ComicDetail> getComicDetail(String comicSlug);
  Future<List<ComicChapter>> getChapters(String comicSlug); // lengkap, terbaru dulu
  Future<List<ComicPage>> getChapterPages(String chapterSlug);
}

sealed class SourceError implements Exception { String get message; }
// NetworkError, ChallengeError(Uri url), ParseError, NotFoundError, RateLimitError, UnsupportedSourceError

class SourceConfig { static SourceConfig parse(String json); String id, name, language; int version; List<Uri> mirrors; String toJson(); }
// parse melempar ConfigError(String message) bahasa Indonesia; bagian latest/popular/search/detail/chapters/pages sesuai spec
int compareChapters(ComicChapter a, ComicChapter b); // nomor turun, tanpa nomor di akhir, lalu tanggal turun
```

- [ ] **Step 1: Tes.** `contoh di docs lolos parse`; ditolak: `schema: 2`, id `AB`, mirror `http://`, `https://127.0.0.1`, `https://[::1]`, `https://localhost`, `https://x.local`, `https://x.internal`, `https://u@x.example`, `https://x.example/path`, 0 dan 6 mirror, header `Cookie`, selektor 201 karakter, regex 201 karakter, regex tidak sah, berkas 65537 byte, JSON bukan objek; bagian `popular` tidak ada → parse sukses.
- [ ] **Step 2: Implementasi.** Parser manual tanpa paket skema; field tak dikenal diabaikan.
- [ ] **Step 3: Commit** `feat(mobile): kontrak dan skema sumber`. Lulus: workflow hijau.

---

### Task 2: DoH, SourceHttp, tantangan, SourceImage

**Files:** Create `net/{address_guard,doh_resolver,source_http,challenge}.dart`, `ui/source_image.dart`, `test/sources/{net_test,challenge_test}.dart`; Modify `mobile/pubspec.yaml` (`dio`)

**Interfaces — Consumes:** `SourceError`. **Produces:**

```dart
bool isBlockedAddress(InternetAddress a); // loopback, privat, link-local, ULA, 0.0.0.0, IPv4-mapped
enum DohMode { cloudflare, google, off }
enum DnsUsed { doh, system }
class DohResolver {
  DohResolver({required DohMode Function() mode, DohTransport? transport, SystemLookup? systemLookup, DateTime Function()? now});
  Future<({List<InternetAddress> addresses, DnsUsed used})> resolve(String host);
}
HttpClient createSourceHttpClient(DohResolver resolver);
class SourceResponse { int status; Map<String, List<String>> headers; Uint8List bytes; Uri url; String get body; }
abstract class SourceHttp { Future<SourceResponse> get(Uri url, {Map<String, String> headers = const {}}); }
class DioSourceHttp implements SourceHttp {}
bool isChallenge(SourceResponse r);
class SourceImage extends ConsumerWidget { SourceImage({required Uri url, Map<String, String> headers, void Function(bool ok, int bytes, Duration took)? onResult}); }
```

- [ ] **Step 1: Tes.** `isBlockedAddress` untuk `127.0.0.1`, `10.0.0.1`, `172.16.0.1`, `192.168.1.1`, `169.254.1.1`, `::1`, `fc00::1`, `::ffff:127.0.0.1` → true; `93.184.216.34` → false. Resolver (transport tiruan): parse A/AAAA; TTL 5 → cache 30 detik; transport gagal → `used == DnsUsed.system`; `off` → transport tidak dipanggil; hasil `192.168.1.1` → `NetworkError`. `get`: skema `http` ditolak; redirect ke `http://` atau ke host beralamat privat ditolak (maks 5 redirect, diikuti manual); 404 → `NotFoundError`; 429 → `RateLimitError`; 403 + header `cf-mitigated` → `ChallengeError`.
- [ ] **Step 2: Implementasi.** `connectionFactory`: resolve, buang alamat terlarang, `Socket.startConnect(ip)` lalu `SecureSocket.secure(socket, host: uri.host)`, dibungkus `ConnectionTask`, coba alamat berurutan. Bootstrap DoH: `1.1.1.1`/`1.0.0.1`, `8.8.8.8`/`8.8.4.4` dengan nama host untuk SNI. Respons dibatasi 10 MB.
- [ ] **Step 3: Commit** `feat(mobile): DoH dan klien sumber`. Lulus: workflow hijau.

---

### Task 3: MangaDexAdapter

**Files:** Create `adapters/mangadex_adapter.dart`, `test/sources/mangadex_test.dart`, `test/sources/fake_source_http.dart`

**Interfaces — Consumes:** `SourceHttp`, model, `kAppVersion`, `compareChapters`. **Produces:** `MangaDexAdapter(SourceHttp http)` dengan `id == 'mangadex'`; `Future<void> reportImage(Uri url, {required bool success, required int bytes, required Duration duration})`; `SourceHttp` mendapat `Future<SourceResponse> postJson(Uri url, Object body)`.

- [ ] **Step 1: Cek dokumentasi.** Cari lewat WebSearch halaman `api.mangadex.org/docs` (search, feed, at-home, limitations); catat beda dari rencana.
- [ ] **Step 2: Tes** (JSON tiruan): daftar terbaru memakai `order[latestUploadedChapter]=desc`, populer `order[followedCount]=desc`, rating hanya `safe`+`suggestive`, `includes[]=cover_art`; cover `https://uploads.mangadex.org/covers/{manga}/{file}.256.jpg`; judul jatuh `id` → `en` → pertama; feed dua halaman digabung, terbaru dulu, `scanlationGroup` terisi; chapter dengan `externalUrl` dan `pages: 0` → `getChapterPages` melempar `UnsupportedSourceError`; nomor `null` dan `"10.5"`; `offset` tidak melewati 10000; `reportImage` hanya mengirim untuk host di luar `mangadex.org`.
- [ ] **Step 3: Implementasi.** Antrean internal: jeda 200 ms; `/at-home/server` maks 40 per menit. Laporan ke `https://api.mangadex.network/report`, gagalnya diabaikan.
- [ ] **Step 4: Commit** `feat(mobile): adapter MangaDex`. Lulus: workflow hijau.

---

### Task 4: ConfigurableHtmlAdapter

**Files:** Create `adapters/{value_picker,configurable_html_adapter}.dart`, `test/sources/html_adapter_test.dart`, `test/fixtures/{list,detail,chapters,pages}.html`; Modify `pubspec.yaml` (`html`), `config/source_config.dart` (uji selektor)

**Interfaces — Consumes:** `SourceConfig`, `SourceHttp`. **Produces:** `ConfigurableHtmlAdapter(SourceConfig config, SourceHttp http)`; `Future<String?> pickValue(Element root, ValueSpec spec, {RegexRunner? runner})`; `String? normalizeSlug(String raw)`.

- [ ] **Step 1: Tes** dengan fixture fiktif: daftar + `hasNext`; `{query}` di-encode; kartu tanpa judul dilewati; halaman tanpa satu pun kartu cocok tetapi badan > 500 karakter → `ParseError`; detail; chapter `10,5` → 10.5, tanpa nomor di akhir; `{page}` chapter berhenti di `hasNext` salah atau 50 halaman; halaman memakai `data-src` lalu `src`, URL relatif diselesaikan, header `Referer` berisi mirror aktif; `attrFallback`; `normalizeSlug`: `a/chapter-1` diterima, `..`, `//x`, `javascript:` ditolak; mirror 1 gagal/503 → mirror 2 dipakai dan diingat; tantangan → `ChallengeError`, mirror 2 tidak dicoba; selektor tak didukung (`a:nth-child(2)` bila `package:html` menolaknya) → `ConfigError` saat parse config.
- [ ] **Step 2: Implementasi.** Regex lewat `Isolate` dengan batas 1 detik lalu `kill`; `RegexRunner` bisa diganti di tes. Bagian config tidak ada → `UnsupportedSourceError`.
- [ ] **Step 3: Commit** `feat(mobile): adapter HTML dari JSON`. Lulus: workflow hijau.

---

### Task 5: SourceManagerService

**Files:** Create `source_manager.dart`, `title_match.dart`, `test/sources/source_manager_test.dart`

**Interfaces — Consumes:** `ComicSourceAdapter`. **Produces:**

```dart
String normalizeTitle(String t);
double titleSimilarity(String a, String b); // 0..1
class ComicGroup { String title; List<ComicSummary> entries; }
class SearchResult { List<ComicGroup> groups; Map<String, SourceError> failures; }
class SourceManagerService {
  SourceManagerService(List<ComicSourceAdapter> Function() activeSources);
  Future<SearchResult> search(String query);
  Future<List<ComicSummary>> findAlternatives(String title, {required String excludeSourceId});
}
```

- [ ] **Step 1: Tes** (adapter tiruan, `fakeAsync`): `One-Hour Hero!` dan `one hour hero` satu kelompok; `Hero` vs `Hero 2` dan `Solo Farming` vs `Solo Leveling` terpisah; satu sumber melempar dan satu menggantung 15 detik → hasil sisanya ada, dua entri `failures`; permintaan berjalan paralel; `findAlternatives` satu hasil terbaik per sumber, tanpa sumber asal; query kosong → tanpa permintaan.
- [ ] **Step 2: Implementasi.** Angka dalam judul harus sama agar dikelompokkan; di luar itu ambang dipilih sehingga tes lulus.
- [ ] **Step 3: Commit** `feat(mobile): pencarian lintas sumber`. Lulus: workflow hijau.

---

### Task 6: Penyimpanan, impor, layar, deep link

**Files:** Create `config/{source_store,config_importer}.dart`, `providers.dart`, `ui/{source_settings_screen,import_screen,source_test_screen}.dart`, `test/sources/{source_store_test,source_screens_test}.dart`; Modify `core/router.dart`, `features/settings/settings_screen.dart`, `features/profile/profile_screen.dart` (gear untuk tamu), `main.dart`, `pubspec.yaml` (`file_picker`, `url_launcher`, `path_provider`), `android/app/src/main/AndroidManifest.xml`, `test/fakes.dart`

**Interfaces — Consumes:** semua di atas. **Produces:**

```dart
abstract class SourceStore { Future<List<SourceConfig>> load(); Future<void> save(SourceConfig c); Future<void> remove(String id);
  Future<Set<String>> disabledIds(); Future<void> setEnabled(String id, bool on); Future<DohMode> dohMode(); Future<void> setDohMode(DohMode m); }
class ConfigImporter { ConfigImporter(SourceHttp http); Future<SourceConfig> fromUrl(String url); }
final sourceManagerProvider = Provider<SourceManagerService>(...);
```

Rute `/pengaturan/sumber`, `/pengaturan/sumber/impor?url=`, `/pengaturan/sumber/uji/:id`, `/pengaturan/sumber/cari`. Key: `sumber`, `impor`, `impor-url`, `impor-ambil`, `impor-berkas`, `impor-tempel`, `impor-simpan`, `saklar-<id>`, `hapus-<id>`, `doh`, `cari-semua`, `buka-browser`.

- [ ] **Step 1: Tes.** Store: simpan/muat/hapus; berkas rusak dilewati; `id` `mangadex` dari user ditolak. Layar: tamu membuka Pengaturan → `Sumber` ada, Lapor dan Keluar tidak; tempel JSON → pratinjau (nama, host mirror, peringatan) → baru tersimpan setelah `impor-simpan`; `id` sama atau versi lebih rendah → dialog konfirmasi; `ChallengeError` → pesan + `buka-browser`; deep link `risuumik://install-ext?url=https://komik.example/s.json` → layar impor terisi, nol permintaan; `url=http://...` → pesan tolak.
- [ ] **Step 2: Implementasi.** Config di `getApplicationSupportDirectory()/sources/<id>.json`; status dan DoH di `shared_preferences`. `redirect` go_router mencocokkan skema `risuumik` + host `install-ext`. Intent-filter `VIEW` + `DEFAULT` + `BROWSABLE`, `data android:scheme="risuumik" android:host="install-ext"`; `queries` untuk `https` agar `url_launcher` jalan. Layar uji: Terbaru/Populer, cari, grid `SourceImage`, chapter, jumlah halaman + gambar pertama, label DoH/DNS sistem, kredit MangaDex dan grup.
- [ ] **Step 3: Commit** `feat(mobile): Pengaturan Sumber dan impor`. Lulus: workflow hijau.

---

### Task 7: Review akhir dan cek di HP

- [ ] **Step 1:** Reviewer terpisah memeriksa seluruh diff terhadap spec, termasuk anti-tujuan dan Review Focus.
- [ ] **Step 2:** Perbaiki temuan, commit `fix(mobile): temuan review Prompt 3`.
- [ ] **Step 3: Cek user di HP:** MangaDex daftar, cari, chapter, gambar; DoH Cloudflare/Google/Nonaktif, label DNS benar; impor contoh lewat tempel dan deep link (app tertutup dan terbuka); hapus sumber; tamu bisa membuka Sumber.

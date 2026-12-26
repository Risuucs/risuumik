# RisuuMik

Aplikasi baca komik Android (Flutter) dan web portal (Next.js), dengan backend Supabase.

| Folder | Isi |
|---|---|
| `mobile/` | Aplikasi Flutter (versi Flutter 3.47.9) |
| `web/` | Website Next.js, di-deploy ke Vercel |
| `supabase/` | Migrasi dan tes SQL |
| `extensions/` | Katalog sumber |
| `docs/` | Format JSON sumber dan dokumen desain |

## Supabase

Jalankan file di `supabase/migrations/` berurutan lewat SQL Editor. Jangan jalankan isi `supabase/tests/` di proyek produksi.

## Web di Vercel

1. Import repo ini, lalu atur **Root Directory** ke `web`.
2. Isi environment variables sesuai `web/.env.example`. Kunci rahasia tidak boleh memakai awalan `NEXT_PUBLIC_`.
3. Opsional, **Ignored Build Step**: `git diff --quiet HEAD^ HEAD -- .` agar commit di luar `web/` tidak di-build.

## GitHub Actions

| Workflow | Jalan saat | Hasil |
|---|---|---|
| Android APK | push ke `main` yang mengubah `mobile/` | artifact `risuumik.apk` untuk tes |
| Rilis APK | push tag `vX.Y.Z` | `risuumik.apk` di GitHub Releases |

Repository Variables: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`.
Secrets: `DEBUG_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_BASE64`, `RELEASE_STORE_PASSWORD`.

## Membuat kunci rilis (sekali saja)

Di PowerShell, di folder **di luar** proyek:

```powershell
keytool -genkeypair -v -keystore risuumik-release.keystore -alias risuumik -keyalg RSA -keysize 2048 -validity 10000
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\risuumik-release.keystore")) | Set-Clipboard
```

Bila `keytool` tidak dikenali dan Android Studio terpasang, ganti `keytool` dengan `& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`.

Simpan isi clipboard sebagai secret `RELEASE_KEYSTORE_BASE64`, dan sandinya sebagai `RELEASE_STORE_PASSWORD`. Cadangkan file keystore dan sandi di tempat pribadi. Jika hilang, pembaruan tidak bisa menimpa aplikasi yang sudah terpasang.

## Menerbitkan rilis

1. Naikkan `version:` di `mobile/pubspec.yaml` dan `kAppVersion` di `mobile/lib/core/app_version.dart` (angka setelah `+` harus selalu naik), lalu commit dan push. Rilis pertama bisa memakai `0.1.0+1`.
2. Buat dan push tag yang sama dengan versi:

   ```bash
   git tag v0.1.0
   git push origin v0.1.0
   ```

3. Tunggu workflow **Rilis APK** hijau.
4. Buka ringkasan workflow, salin SQL, lalu jalankan di Supabase SQL Editor. SQL yang sama ada di Releases (`app_releases.sql`).
5. Web menampilkan tombol unduh dalam sekitar 1 menit.

Repo harus publik agar pengunjung web bisa mengunduh APK.

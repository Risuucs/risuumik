# Format JSON sumber (versi 1)

Contoh lengkap: [sources-example.json](sources-example.json). Berkas maksimal 64 KB. Muat hanya sumber yang resmi atau mengizinkan pemakaian ini.

| Kunci | Wajib | Isi |
|---|---|---|
| `schema` | ya | `1` |
| `id` | ya | huruf kecil, angka, `-`; 2-32 |
| `name` | ya | maks 60 |
| `language` | ya | kode bahasa, contoh `id` |
| `version` | ya | bilangan bulat mulai 1 |
| `mirrors` | ya | 1-5 alamat `https://host` tanpa path; bukan IP atau nama internal; urutan = prioritas |
| `headers` | tidak | hanya `Referer`, `Accept-Language`; `{mirror}` diganti mirror aktif |
| `latest`, `popular`, `search` | tidak | `path`, `item`, `title`, `slug`, `cover`, `latestChapter`, `hasNext` |
| `detail` | tidak | `path`, `title`, `cover`, `description`, `status`, `genres` |
| `chapters` | tidak | `path`, `item`, `slug`, `title`, `number`, `date`, `hasNext` |
| `pages` | tidak | `path`, `item`, `attrs` |

Bagian yang tidak diisi berarti fitur itu tidak didukung sumber.

- `path` diawali satu `/`. `search` wajib memuat `{query}`; `detail`, `chapters`, `pages` wajib memuat `{slug}`. `{page}` mulai dari 1.
- `item` dan `hasNext` adalah selektor CSS (maks 200 karakter).
- Nilai lain berbentuk `{ "selector", "attr", "regex", "attrFallback" }`. `attr` bawaan `text`. Tanpa `selector` berarti elemen `item` itu sendiri. `regex` (maks 200) mengambil grup 1.
- `attrs` di `pages`: 1-5 atribut, yang pertama terisi dipakai.

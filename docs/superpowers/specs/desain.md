# RisuuMik Web — Sistem Desain (`desain.md`)

Panduan ini menjadi acuan tunggal untuk menjaga konsistensi tampilan web RisuuMik (`https://risuumik.my.id`). Terinspirasi dari estetika kartu bento modern, hierarki tipografi tegas, sudut membulat lembut, dan aksen visual bergaya *gaming/anime dashboard*, namun disesuaikan sepenuhnya ke tema gelap **Deep Navy** yang nyaman untuk membaca komik dalam waktu lama.

---

## 1. Prinsip Desain Utama
1. **Nyaman di Mata (Reading-First):** Latar belakang gelap (`#0B0F17`) dengan kontras teks lembut agar sesi baca malam tetap nyaman.
2. **Struktur Bento & Modular:** Konten dikelompokkan dalam kartu-kartu rapi (`rounded-2xl`) dengan ruang bernapas (`gap`) yang lega, menghindari tampilan kotak kaku yang menumpuk.
3. **Aksen Bermakna:** Warna biru elektrik dan *cyan* hanya dipakai untuk elemen interaktif utama, indikator progres (EXP/Level), dan penanda status aktif.
4. **Ringan & Tanpa Gangguan:** Bebas iklan, pop-up agresif, dan tracker pihak ketiga. Hormati preferensi aksesibilitas `prefers-reduced-motion`.

---

## 2. Palet Warna (Dark Navy Edition)

| Token | Nilai Hex | Kegunaan |
| :--- | :--- | :--- |
| `--bg-base` | `#0B0F17` | Latar belakang utama seluruh halaman |
| `--bg-surface` | `#111827` | Permukaan kartu utama, panel modal, navbar |
| `--bg-elevated` | `#1A2332` | Kartu bertingkat, input form, tombol sekunder, state hover |
| `--border-subtle` | `rgba(148, 163, 184, 0.14)` | Garis tepi tipis kartu dan pemisah bagian |
| `--border-focus` | `#38BDF8` | Border aktif pada input dan kartu interaktif |
| `--accent-primary` | `#2563EB` | Tombol aksi utama (`Simpan`, `Mulai Baca`, tab aktif) |
| `--accent-glow` | `#38BDF8` | Aksen *cyan* untuk angka statistik, progres bar, tautan aktif |
| `--text-primary` | `#F8FAFC` | Judul halaman, nama pengguna, teks utama |
| `--text-muted` | `#94A3B8` | Subjudul, metadata, label input, timestamp |
| `--danger` | `#F43F5E` | Pesan error validasi dan tombol hapus |

**Gradasi Hero & Banner:**
- Gunakan gradasi lembut gelap-ke-biru di atas gambar banner agar teks tetap terbaca tajam:
  `linear-gradient(120deg, rgba(11, 15, 23, 0.92) 30%, rgba(30, 58, 138, 0.45) 100%)`

---

## 3. Tipografi & Hierarki
- **Font Utama:** `Plus Jakarta Sans` (terkunci), lewat `next/font/google` di `web/src/app/layout.tsx`.
- **Skala Tipografi:**
  - **Hero Title:** `clamp(1.75rem, 4vw, 2.75rem)`, *extrabold*, *tracking-tight*.
  - **Section Title:** `1.25rem` (`20px`), *bold*.
  - **Card Title / Username:** `1rem` (`16px`), *bold*.
  - **Body / Deskripsi:** `0.875rem` (`14px`), *regular*, `line-height: 1.6`.
  - **Metadata / Pill Label:** `0.75rem` (`12px`), *semibold*.
- **Angka Statistik:** Gunakan `font-variant-numeric: tabular-nums` pada level, EXP, jumlah chapter, dan menit membaca agar angka tidak bergeser saat berubah.

---

## 4. Bentuk, Radius & Kedalaman (Bento Style)
- **Hero Banner & Modal:** `rounded-3xl` (`24px`).
- **Kartu Konten & Panel Profil:** `rounded-2xl` (`16px`).
- **Input Form & Sub-kartu Statistik:** `rounded-xl` (`12px`).
- **Tombol, Badge Gelar & Filter Pill:** `rounded-full` (`9999px`).
- **Efek Kedalaman:** Hindari bayangan hitam pekat. Gunakan kombinasi warna latar bertingkat (`--bg-surface` di atas `--bg-base`) dan border tipis 1px (`--border-subtle`). Khusus efek kaca (*glassmorphism*) pada navbar melayang dan overlay tombol, gunakan `backdrop-filter: blur(12px)`.

---

## 5. Komponen Utama

### A. Hero Banner (Beranda / Highlight Komik)
- Terinspirasi dari banner karakter modern: tata letak melebar dengan ilustrasi di sisi kanan dan teks (judul, sinopsis singkat 2 baris, tombol **Baca Sekarang**) di sisi kiri.
- Sediakan indikator slide minimalis berupa garis *pill* di kiri bawah banner.
- Di layar HP (`390px`), teks berada di bagian bawah banner di atas *gradient scrim* agar wajah karakter tetap terlihat jelas.

### B. Kartu Profil & Statistik (Bento Grid)
- **Header Profil:** Avatar bulat dengan bingkai tipis bercahaya biru halus, nama tampilan, `@username #tag`, dan **TitleBadge** berikon SVG monokrom putih.
- **Kartu Level & EXP:** Progress bar membulat (`rounded-full`) dengan gradasi biru elektrik ke *cyan* dan label angka `EXP saat ini / target`.
- **Kartu Statistik Baca (3 Kolom):** `Chapter dibaca`, `Komik dibaca`, dan `Menit membaca` ditata sejajar dengan angka besar berwarna `--accent-glow` dan label ringkas di bawahnya.

### C. Badge Gelar (`TitleBadge`)
- Bentuk *pill* (`rounded-full`) dengan teks `whitespace-nowrap`, border tipis terang, dan ikon SVG garis monokrom putih (bukan emoji berwarna).
- **Ukuran:** `sm` untuk Komentar, Obrolan, dan Ulasan; `md` untuk halaman Profil.
- **Warna Gelar:**
  - `Developer`: Biru elektrik + border cyan (`</>`)
  - `Rakyat` (Lv 1–9): Slate `#334155` / border `#64748B`
  - `Knight` (Lv 10–49): Baja `#475569` / border `#CBD5E1`
  - `Baron` (Lv 50–149): Perunggu `#78350F` / border `#D97706`
  - `Viscount` (Lv 150–249): Zamrud `#065F46` / border `#34D399`
  - `Count` (Lv 250–399): Teal `#115E59` / border `#2DD4BF`
  - `Marquess` (Lv 400–549): Ungu `#581C87` / border `#C084FC`
  - `Duke` (Lv 550–699): Crimson `#881337` / border `#FB7185`
  - `Prince` (Lv 700–849): Oranye `#9A3412` / border `#FB923C`
  - `King` (Lv 850–999): Emas `#A16207` / border `#FACC15` + *subtle glow* statis
  - `Emperor` (Lv 1000): Gradasi `#450A0A` ke `#7F1D1D` / border `#FDE047` + *subtle glow* statis

### D. Kartu Ulasan, Komentar & Obrolan
- Baris header selalu menggunakan `flex-wrap` dan `min-w-0` agar nama panjang + badge gelar + waktu tidak pernah saling mencekik atau meluap di layar `390px`.
- Pada kartu ulasan akun, hindari menumpuk pill ganda yang berulang di sebelah kanan nama — biarkan nama pengguna mendapat ruang lebar penuh.

### E. Navigasi
- **Desktop:** Top navbar tipis semi-transparan (`backdrop-blur`) dengan logo di kiri, menu utama di tengah, dan tombol pencarian / chat / profil di kanan.
- **Mobile (`< 768px`):** Bottom navigation bar melayang (*floating pill*) dengan 5 tab utama (`Home`, `Komik`, `Pustaka`, `Komunitas`, `Profil`) dan penanda garis biru tipis di tab aktif.

### F. Tombol & Input Form
- **Tombol Utama:** Latar `#2563EB`, teks putih *bold*, radius penuh/12px, efek transisi halus saat ditekan (`scale(0.98)`).
- **Filter & Chip Pencarian:** Gaya *pill* (`rounded-full`) dengan scroll horizontal rapi atau `flex-wrap` agar tidak terpotong kasar di tepi layar.
- **Upload Foto:** Tidak memakai input bawaan browser; gunakan tombol *custom* berikon galeri dengan pratinjau bulat dan modal crop 1:1.

---

## 6. Responsivitas & Aksesibilitas
- **Mobile-First (`390px`):** Semua komponen wajib diuji di lebar `390px`, `768px`, dan `1280px`.
- **Target Sentuh:** Tombol interaktif minimal berukuran `40px–44px` agar nyaman ditekan ibu jari.
- **Animasi:** Gunakan durasi cepat (`150ms–250ms`, *ease-out*) untuk transisi hover, modal, dan pergantian tab. Bungkus animasi dekoratif dengan `@media (prefers-reduced-motion: reduce)`.
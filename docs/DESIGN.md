# Ace Padel: rancangan tampilan

Satu tema terang, mengikuti identitas hellens: brand kit sosial media dan workspace.hellens.dev.

## Arsitektur

```
lib/core/theme/app_theme.dart   warna, huruf, bayangan, ThemeData
lib/core/widgets/app_kit.dart   kartu, chip, tag, menu, sheet
lib/core/widgets/ap_poster.dart poster hellens dan grafik (batang, busur)
lib/core/widgets/ap_banners.dart korsel poster, aksi cepat, foto lapangan
lib/screens/                    hanya menyusun komponen
assets/art/                     aktor dan benda 3D tanpa latar (Google Flow)
```

## Warna

| Token | Nilai | Pakai |
|---|---|---|
| `cloud` | #EEF1F8 | latar halaman |
| `surface` | #FFFFFF | kartu |
| `ink` / `navy` | #07104A | teks, kartu gelap, bar navigasi |
| `slate` | #59607C | teks pendukung |
| `blue` | #1B46E4 | aksi utama, harga |
| `blueLight` / `blueDeep` | #3F7BFF / #0A1F9E | gradasi poster |
| `lime` | #B8FF12 | hanya di atas biru atau navy |

## Huruf

- Plus Jakarta Sans. Judul 800, rapat, huruf biasa (bukan KAPITAL semua).
- Damion hanya satu baris pemanis di dalam poster.

## Bentuk

- Kartu radius 24, tanpa garis tepi, bayangan biru tipis (`kCardShadow`).
- Tombol pil; biru dan lime punya bayangan padat 4 px.

## Aturan layar

1. Satu poster per layar, di paling atas. Judul putih, baris kedua lime.
2. Tanpa label kecil di atas judul. Tag hanya untuk status.
3. Grafik hanya dari data yang benar-benar ada.
4. Keadaan kosong memakai `AppEmptyState` dengan benda 3D.
5. Target sentuh minimal 48dp.

## Aktor dan aset tanpa kotak

- `APCallout`: aktor atau benda 3D transparan langsung di latar halaman, satu ajakan pendek.
- `APPoster(pop: ...)`: kepala atau raket aktor menyembul di atas kartu.
- `SectionHeader(art: ...)`: benda 3D kecil di depan judul seksi.
- Aset ada di `assets/art/` (WebP transparan).

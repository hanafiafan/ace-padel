# Audit UI Ace Padel (2026-12-28)

Emulator Android 36 (1080x2400), build debug, server lokal. Skala 0-4.

| Dimensi | Skor | Temuan utama |
|---|---|---|
| Aksesibilitas | 1 | Hanya 11 label/tooltip di kode; tombol ikon di header tanpa label; stepper sewa alat +/- sekitar 28 dp (minimum 48) |
| Performa | 2 | Hanya 1 daftar tervirtualisasi (dari pembacaan kode, tidak diukur) |
| Tema | 1 | 393 `Color(0x`, 504 `fontSize:` ditulis langsung di layar |
| Konvensi Android | 1 | Sudut terpotong, judul kapital miring, navigasi bawah kustom |
| Adaptivitas | 1 | Hanya lebar dibatasi (tidak diuji di tablet/landscape) |
| **Total** | **6/20** | Perlu perombakan |

## P1
- Login: badge "SERVE & SCORE" menimpa logo.
- ~~Login: tautan "Panduan & Credentials Google Console" tampil ke pengguna.~~ Keliru: hanya tampil di build debug (`kDebugMode`).
- Beranda: label bulan tertulis tetap "Nov 2026" (`home_screen.dart:407`) padahal tanggalnya Des 2026.
- Pengaturan: "Audio Whistle & Padel FX" dan "Sinkronisasi Apple / Health Connect" tidak tersambung ke apa pun.
- Jarak "1.5 km" dan "10 min" ditulis tetap (`widgets.dart:166`, `:417`).
- Target sentuh di bawah 48 dp (stepper sewa alat).

## P2
- Beranda terlalu padat: beberapa jalan menuju booking yang sama (Quick Start, hero, pencarian, Sewa Court, tab Courts).
- Teks hiasan: "PADEL ARENA ZONE", "RADAR ARENA • LIVE", "// MATCH", "HARDWARE & HAPTIC ENGINE", "TELEMETRI".
- 210 pemakaian italic; hierarki judul hilang.
- Latar bergaris/berkisi di balik konten mengurangi keterbacaan.
- Campuran Indonesia dan Inggris (Home, Courts, Bookings, "Your Momentum", "Book").
- Dua gaya app bar (Material biasa vs judul miring kapital).
- Halaman konfirmasi: daftar sewa alat sangat panjang sebelum ringkasan harga.

## Arsitektur
- 19.760+ baris; `booking_screen` 1.848, `confirm_screen` 1.801, `venue_dashboard_screen` 1.495, `home_screen` 1.492.
- `data.dart` 2.031 baris (model + data contoh), `store.dart` 962 baris (semua state).
- Token warna/tema ada di `core/theme` tetapi banyak dilewati.
- `DESIGN.md` sudah tidak sesuai dengan aplikasi.

## Sudah baik
- Alur booking sampai e-tiket QR berjalan.
- Tema terang dan gelap, empty state, halaman Bantuan dan Metode Pembayaran cukup bersih.
- State sederhana (`ChangeNotifier`) dan ada tes (`test/`, `server/test`, `.maestro`).

## Belum diaudit
Mabar, Daftar akun, Portal Mitra, Match Recap Story, lembar DOKU, skala font besar, TalkBack.

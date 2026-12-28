<p align="center">
  <img src="assets/icon/app_icon.png" width="160" alt="Logo Wedding Management" />
</p>

<h1 align="center">Wedding Management</h1>

<p align="center">
  Aplikasi perencanaan pernikahan dengan nuansa neumorphism untuk mengelola persiapan, vendor, tamu, anggaran, dan pembayaran dalam satu tempat.
</p>

## Fitur

- **Dashboard** ringkasan hari menuju pernikahan, total anggaran, pembayaran, dan progres.
- **Persiapan** untuk mengelola vendor, checklist, lamaran, seserahan, pengingat, dan tamu undangan.
- **Keuangan** untuk mencatat anggaran, transaksi pemasukan dan pengeluaran, serta cicilan pembayaran.
- **Laporan** dengan filter periode dan ekspor laporan PDF.
- **Profil** untuk mengatur data pernikahan, kategori, tema warna, dan cadangan data.
- **Backup & Restore** data dalam format JSON.
- **Notifikasi pengingat** untuk jadwal dan pembayaran.
- **Tema light dan dark** dengan kontrol neumorphism yang konsisten.

## Teknologi

- Flutter 3.50 dan Dart 3.14
- Riverpod untuk state management
- GoRouter untuk navigasi
- SQLite (`sqflite`) untuk penyimpanan lokal
- `fl_chart` untuk grafik keuangan
- `flutter_local_notifications` untuk pengingat
- `google_fonts` dan `lucide_icons_flutter` untuk tipografi dan ikon

## Logo

Logo aplikasi tersedia di `assets/icon/app_icon.png` dengan sumber vektor di `assets/icon/app_icon.svg`. Logo yang sama digunakan untuk ikon launcher Android dan tampilan splash screen neumorphism.

## Menjalankan Proyek

```bash
flutter pub get
flutter run
```

## Verifikasi

```bash
flutter analyze
flutter test
```

## Struktur Singkat

```text
lib/
  app/            konfigurasi aplikasi, tema, router, dan shell utama
  core/           database, layanan, utilitas, dan widget neumorphism
  features/       modul fitur per area aplikasi
assets/
  icon/           logo aplikasi
test/             unit test dan widget test
```

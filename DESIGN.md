# DESIGN.md — Rancangan Migrasi UI ke Neumorphism (Soft UI)

Dokumen ini merancang migrasi tampilan aplikasi **Wedding Management** dari gaya *flat bordered Material 3* menuju **Neumorphism (Soft UI)** untuk mode terang (*Light Mode*) dan gelap (*Dark Mode*), sambil memastikan fitur **ubah warna aksen di `ProfileScreen`** tetap berfungsi penuh dan terintegrasi secara dinamis ke seluruh komponen.

---

## 1. Analisis Arsitektur UI & Tema Saat Ini

Berdasarkan penelusuran codebase saat ini:

- **Entry & Theme Binding (`lib/app/app.dart`)**:
  - `WeddingApp` (`ConsumerWidget`) memantau `themeColorProvider` (`accentColor`) dan meneruskannya ke `AppTheme.lightTheme(accentColor)` dan `AppTheme.darkTheme(accentColor)` dengan `themeMode: ThemeMode.system`.
- **State & Persistensi Warna Aksen (`lib/app/theme/theme_provider.dart`)**:
  - `themeColorProvider` (`StateNotifierProvider<ThemeColorNotifier, Color>`) menyimpan warna aksen ke `SharedPreferences` dengan key `'theme_accent_color'` (`color.toARGB32()`), default `Color(0xFF6546E8)`.
- **Pemilih Warna di Profil (`lib/features/profile/presentation/profile_screen.dart`)**:
  - `_SettingsCard` menyediakan baris `"Warna Aksen"` yang memanggil `_showColorPicker(context, ref)`.
  - `_showColorPicker` menampilkan `AlertDialog` berisi `ColorPicker` (`package:flutter_colorpicker/flutter_colorpicker.dart`, `PaletteType.hsvWithHue`, `enableAlpha: false`) dan memanggil `ref.read(themeColorProvider.notifier).setColor(selectedColor)`.
- **Sistem Palet & Komponen (`lib/app/theme/app_theme.dart`)**:
  - `AppPalette` memiliki konstanta statis `AppPalette.light` dan `AppPalette.dark` (`ink`, `muted`, `line`, `surface`, `background`, `softPrimary`, `softBg`, `softSuccess`, `shadow`).
  - **Catatan penting**: `softPrimary` saat ini masih hardcoded (`0xFFF0EDFF` di light, `0xFF2F2A52` di dark) sehingga tidak ikut berubah saat pengguna mengganti warna aksen.
  - Seluruh card, input, dan container saat ini memakai `elevation: 0` dengan border `1px` (`palette.line`).
- **Sebaran UI (`lib/features/*/presentation/` & `lib/core/widgets/`)**:
  - `AnimatedBottomNav` (`lib/core/widgets/animated_bottom_nav.dart`)
  - `FormSheetScaffold` (`lib/features/preparation/presentation/sheets/form_sheet_scaffold.dart`)
  - 5 layar utama di `MainShell` (`DashboardScreen`, `PreparationScreen`, `FinanceScreen`, `ReportsScreen`, `ProfileScreen`)
  - Detail screens (`VendorDetailScreen`, `TransactionDetailScreen`, `InstallmentDetailScreen`), tab persiapan (`vendor_tab`, `checklist_tab`, `engagement_tab`, `dowry_tab`, `reminder_tab`, `guest_tab`), form sheets, dan alur onboarding (`SplashScreen`, `OnboardingScreen`, `SetupProfileScreen`, `EditProfileScreen`).

---

## 2. Prinsip Desain Neumorphism untuk Aplikasi Ini

Neumorphism mengandalkan **kesatuan warna antara latar belakang (`background`) dan permukaan elemen (`surface`)** yang dibentuk oleh **dua bayangan berlawanan** (cahaya dari kiri-atas dan bayangan di kanan-bawah).

### 2.1 Aturan Dasar Permukaan & Bayangan
1. **Base Surface Unity**: `background` dan `surface` harus menggunakan warna dasar yang sama (atau sangat berdekatan) agar elemen terlihat menyatu/timbul dari material yang sama, bukan mengambang seperti Material elevation biasa.
2. **Hilangkan Border Keras**: Garis `Border.all(color: palette.line)` pada card diganti dengan sistem dual-shadow (atau rim highlight ultra-halus `0.5px–1px` khusus untuk menjaga definisi bentuk di Dark Mode).
3. **3 Kedalaman Utama**:
   - **Extruded (Timbul / Cembung)**: Card ringkasan, item list utama, tombol aksi, container bottom nav, chip tidak aktif.
   - **Inset / Concave (Cekung / Masuk ke dalam)**: TextField / search bar, track progress bar, pill indikator tab aktif di `AnimatedBottomNav`, state tombol saat ditekan (*pressed*).
   - **Flat / Flush**: Item sekunder di dalam card yang sudah timbul (misal baris di dalam `_SettingsCard` atau `_CategoryList`), dipisahkan dengan jarak (*spacing*) atau garis cekung halus (*grooved divider*).

### 2.2 Token Warna Light & Dark Mode

| Token | Light Mode (Rekomendasi) | Dark Mode (Rekomendasi) | Fungsi |
| :--- | :--- | :--- | :--- |
| `base` (`background` & `surface`) | `#EAEBF3` *(cool soft off-white)* | `#1E2030` *(deep slate navy)* | Warna kanvas & permukaan card |
| `lightShadow` | `#FFFFFF` (opacity `0.85–0.95`) | `#2A2D42` (opacity `0.70–0.85`) | Highlight kiri-atas (`Offset(-4, -4)`) |
| `darkShadow` | `#C5C8D8` (opacity `0.80–0.90`) | `#12131E` (opacity `0.85–0.95`) | Bayangan kanan-bawah (`Offset(4, 4)`) |
| `ink` | `#17183D` | `#EAEAF2` | Teks utama |
| `muted` | `#6E718A` | `#9FA0B5` | Teks sekunder / label |
| `grooveLine` | `#D7DAE8` / `#FFFFFF` (dual-line) | `#151624` / `#2B2E42` | Pengganti `Divider` flat |

> **Mengapa base tidak putih murni (`#FFFFFF`) di Light Mode dan tidak hitam pekat (`#000000`) di Dark Mode?**
> Karena *highlight* kiri-atas membutuhkan warna yang lebih terang daripada `base`, dan *shadow* kanan-bawah membutuhkan warna yang lebih gelap daripada `base`. Jika `base` adalah `#FFFFFF` atau `#000000`, efek timbul akan hilang.

---

## 3. Integrasi Fitur Ubah Warna Aksen (`ProfileScreen`)

Fitur ubah warna aksen melalui `themeColorProvider` dan `ColorPicker` di `ProfileScreen` **tetap dipertahankan 100%** dan ditingkatkan agar seluruh elemen Neumorphic merespons warna pilihan pengguna secara konsisten.

### 3.1 Strategi "Neutral Base + Dynamic Accent"
Pengguna bisa memilih warna apa saja lewat HSV `ColorPicker` (mulai dari pastel terang, neon, hingga warna gelap). Agar fisika bayangan Neumorphism tidak rusak oleh warna ekstrem:
- **Warna dasar (`base`, `lightShadow`, `darkShadow`) tetap netral** (atau maksimal mendapat *tint* sangat tipis `2%–3%` dari `accentColor` menggunakan `Color.lerp(neutralBase, accentColor, 0.025)`).
- **Semua token aksen diturunkan secara dinamis** dari `accentColor` (`seedColor`) yang berasal dari `themeColorProvider`:
  - `primary`: `colorScheme.primary` (atau `accentColor` langsung untuk tombol/ikon utama agar sesuai persis dengan pilihan user).
  - `onPrimary`: dihitung otomatis dengan `ThemeData.estimateBrightnessForColor(primary) == Brightness.dark ? Colors.white : const Color(0xFF17183D)` agar teks di atas tombol/FAB tetap terbaca meski user memilih warna aksen terang (misal kuning/cyan).
  - `softPrimary`: `Color.lerp(base, accentColor, isDark ? 0.22 : 0.14)!` — menggantikan nilai hardcoded `0xFFF0EDFF` / `0xFF2F2A52`.
  - `accentLightShadow` & `accentDarkShadow`: untuk tombol CTA atau card beraksen (seperti `_HeroCard`), bayangan dan gradien memakai turunan `accentColor` agar tetap terlihat menyatu.

### 3.2 Perubahan pada `ProfileScreen` (`_showColorPicker`)
- Alur `ProfileScreen` -> `_SettingsCard` -> `"Warna Aksen"` -> `_showColorPicker` **tidak berubah secara fungsional**.
- Peningkatan visual pada dialog color picker:
  - `AlertDialog` menggunakan permukaan Neumorphic (`palette.base` dengan radius `22`).
  - Tambahkan **swatch warna cepat (preset)** di atas/bawah `ColorPicker` (opsional, tetap mempertahankan `ColorPicker` HSV penuh) serta **pratinjau mini Neumorphic** (contoh tombol/pill dengan warna terpilih) sebelum menekan `"Simpan"`.
  - Pastikan tombol `"Simpan"` menggunakan `onPrimary` dinamis sehingga label tetap kontras untuk warna aksen apa pun.

---

## 4. Arsitektur Implementasi di Codebase

### 4.1 Pembaruan Sistem Tema (`lib/app/theme/app_theme.dart`)
Ubah `AppPalette` agar tidak lagi hanya konstanta statis tanpa `accentColor`, atau tambahkan `ThemeExtension<NeuThemeExtension>` ke `ThemeData`:
- `AppPalette.fromSeed(Brightness brightness, Color accentColor)` (atau `AppTheme.of(context)` membaca `Theme.of(context).extension<NeuThemeExtension>()`).
- Dengan `ThemeExtension`, setiap widget yang memanggil `NeuTheme.of(context)` otomatis rebuild saat `themeColorProvider` berubah di `WeddingApp`.
- Token yang disediakan:
  - `base`, `lightShadow`, `darkShadow`
  - `ink`, `muted`, `line`
  - `primary`, `onPrimary`, `softPrimary`, `softSuccess`, `softWarning`, `softError`
  - Helper `List<BoxShadow> extrudedShadows({double distance = 5, double blur = 12})`
  - Helper `BoxDecoration cardDecoration({double radius = 18, Color? color})`

### 4.2 Komponen Primitif Neumorphic (`lib/core/widgets/neu/`)
Karena Flutter `BoxShadow` standar belum mendukung `inset: true` secara bawaan di `BoxDecoration`, buat paket komponen internal di `lib/core/widgets/neu/`:

1. **`neu_container.dart` (`NeuContainer`)**
   - Parameter: `NeuStyle { extruded, flat, concave, inset }`, `borderRadius`, `padding`, `color` (default `neu.base`), `distance`, `blur`, `child`.
   - Untuk mode `inset` (cekung): gunakan `CustomPainter` / `BoxPainter` yang menggambar *inner shadow* pada area terklip (`canvas.clipRRect`), atau teknik layered gradient + `ClipRRect` sehingga tidak perlu menambah dependensi eksternal baru.
2. **`neu_button.dart` (`NeuButton` & `NeuIconButton`)**
   - Menggantikan `ElevatedButton`, `OutlinedButton`, dan `TextButton` berlatar `softPrimary` di area kustom.
   - Mendukung animasi tekan (`AnimatedContainer` `120ms`): saat ditekan (`onTapDown`), bayangan mengecil / berpindah ke `inset` sehingga memberi umpan balik taktil (*tactile press*).
   - Varian: `primary` (berisi `accentColor` + `onPrimary`), `surface` (netral timbul), `soft` (berisi `softPrimary`).
3. **`neu_text_field.dart` / `InputDecorationTheme`**
   - Input form menggunakan container **inset** (`NeuContainer(style: NeuStyle.inset)`) dengan `InputBorder.none`, atau `InputDecorationTheme` dengan `fillColor` sedikit lebih cekung dari `base` dan border fokus `colorScheme.primary`.
4. **`neu_progress_bar.dart` (`NeuProgressBar`)**
   - Track menggunakan `NeuStyle.inset` (`height: 10`), sedangkan bar isi menggunakan warna `accentColor` / semantik (`AppTheme.success`, `AppTheme.warning`, `AppTheme.error`) dengan sudut membulat.
5. **`neu_divider.dart` (`NeuDivider`)**
   - Pengganti `Divider(color: palette.line)`: dua garis tipis `1px` bertumpuk (`darkShadow` di atas, `lightShadow` di bawah) untuk efek alur terukir (*grooved*).

---

## 5. Peta Migrasi Komponen & Layar

### Fase 1 — Fondasi Tema & Primitif
- `lib/app/theme/app_theme.dart`: Implementasi `NeuThemeExtension` / `AppPalette` dinamis berbasis `accentColor` (Light & Dark).
- `lib/app/theme/theme_provider.dart`: Tetap menggunakan `themeColorProvider` & `SharedPreferences` (`_kThemeColorKey`). Tidak ada breaking change.
- `lib/core/widgets/neu/`: Buat `NeuContainer`, `NeuButton`, `NeuProgressBar`, `NeuDivider`.

### Fase 2 — Shell, Navigasi & Sheet Global
- `lib/app/main_shell.dart`: Pastikan `Scaffold.backgroundColor` konsisten dengan `neu.base`.
- `lib/core/widgets/animated_bottom_nav.dart`:
  - Latar nav bar menggunakan `neu.base` dengan bayangan atas halus (`darkShadow` / `lightShadow` lembut) agar terpisah dari konten scroll.
  - Pill indikator aktif (`AnimatedPositioned`) diubah dari kotak `softPrimary` flat menjadi **inset pill** atau **extruded soft-accent pill** dengan ikon & teks menggunakan `accentColor` (`scheme.primary`).
- `lib/features/preparation/presentation/sheets/form_sheet_scaffold.dart`:
  - Modal bottom sheet menggunakan `neu.base`, handle bar cekung di atas, `NeuDivider`, dan tombol aksi bawah (`Batal` netral timbul + `Simpan` aksen timbul).

### Fase 3 — Layar Utama (5 Tab `MainShell`)
- **`ProfileScreen` (`lib/features/profile/presentation/profile_screen.dart`)**:
  - `_ProfileCard` & `_SettingsCard` menggunakan `NeuContainer(style: NeuStyle.extruded, radius: 20)`.
  - Avatar hati (`Icons.favorite`) memakai lingkaran `NeuStyle.inset` atau `extruded` dengan warna ikon `accentColor`.
  - Tombol `Edit`, `Pilih` (Warna Aksen), `Backup`, `Pilih file`, `Kelola`, `Info`, dan pill `Update` memakai `NeuButton` varian `soft` / `surface`.
  - `_showColorPicker` dipertahankan utuh dengan penyesuaian tema dialog Neumorphic.
- **`DashboardScreen` (`lib/features/dashboard/presentation/dashboard_screen.dart`)**:
  - `_HeroCard`: Pertahankan gradien lembut berbasis `accentColor`, ganti border keras dengan dual-shadow Neumorphic; badge/angka countdown menonjol dengan warna `accentColor`.
  - `_StatsGrid`, `_CategoryList`, `_RecentTransactionsList`, `_QuickActionsGrid`: Gunakan `NeuContainer` untuk card dan `NeuProgressBar` untuk ringkasan anggaran.
- **`FinanceScreen` & `BudgetScreen`**:
  - TabBar memakai indikator pill Neumorphic (`NeuStyle.inset` sebagai track tab, `NeuStyle.extruded` / `softPrimary` untuk tab aktif).
  - FAB (`FloatingActionButton.extended`) memakai `accentColor` dengan `onPrimary` dinamis dan shadow lembut.
- **`PreparationScreen` & Tabs (`vendor`, `checklist`, `engagement`, `dowry`, `reminder`, `guest`)**:
  - Card item menggunakan `NeuContainer`, checkbox/status badge menggunakan efek timbul/cekung, progress bar vendor memakai `NeuProgressBar`.
- **`ReportsScreen` (`lib/features/reports/presentation/reports_screen.dart`)**:
  - Card filter periode, container chart `fl_chart`, serta tombol export PDF/CSV dimigrasi ke `NeuContainer` & `NeuButton`.

### Fase 4 — Layar Detail, Form Sheets & Onboarding
- Detail screens: `VendorDetailScreen`, `TransactionDetailScreen`, `InstallmentDetailScreen`.
- Form sheets: `vendor_form_sheet`, `payment_form_sheet`, `transaction_form_sheet`, `installment_form_sheet`, `installment_payment_form_sheet`, `checklist_form_sheet`, `engagement_form_sheet`, `dowry_form_sheet`, `reminder_form_sheet`, `guest_form_sheet`.
- Onboarding & Profil: `SplashScreen`, `OnboardingScreen`, `SetupProfileScreen`, `EditProfileScreen`.

---

## 6. Panduan Performa, Aksesibilitas & Verifikasi

1. **Performa Rendering Shadow**:
   - Hindari `BoxShadow` berlebih di dalam `ListView.builder` yang sangat panjang jika tidak perlu; kelompokkan item serupa dalam satu `NeuContainer` induk (seperti pola `_SettingsCard` dan `_CategoryList`) dan pisahkan dengan `NeuDivider`.
   - Jaga `blurRadius` pada rentang `8.0–16.0` dan hindari `BackdropFilter` di dalam item list.
2. **Kontras & Keterbacaan**:
   - Pastikan seluruh warna teks (`ink`, `muted`) memenuhi rasio kontras minimal 4.5:1 terhadap `neu.base` baik di Light Mode maupun Dark Mode.
   - Pastikan teks di atas `accentColor` (tombol Simpan, FAB, badge) selalu memakai `onPrimary` hasil kalkulasi brightness, bukan hardcoded `Colors.white`.
3. **Pengujian Sebelum Selesai**:
   - Uji perubahan warna aksen di `ProfileScreen` dengan 3 skenario warna: warna gelap (ungu/navy), warna medium (emerald/coral), dan warna terang (kuning/mint) pada **Light Mode** dan **Dark Mode**.
   - Verifikasi `theme_accent_color` tetap tersimpan setelah restart aplikasi.
   - Jalankan `flutter analyze` dan `flutter test` untuk memastikan tidak ada regresi.

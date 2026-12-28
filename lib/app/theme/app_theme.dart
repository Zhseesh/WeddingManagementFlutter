import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Token Neumorphism untuk satu mode terang/gelap.
///
/// Seluruh nilai turunan aksen dihitung dari `accentColor` sehingga fitur
/// ganti warna di ProfileScreen langsung merembes ke semua komponen.
@immutable
class NeuPalette extends ThemeExtension<NeuPalette> {
  final Color base;
  final Color lightShadow;
  final Color darkShadow;
  final Color ink;
  final Color muted;
  final Color line;
  final Color grooveLine;
  final Color grooveHighlight;
  final Color primary;
  final Color onPrimary;
  final Color softPrimary;
  final Color softSuccess;
  final Color softWarning;
  final Color softError;
  final Color accentLightShadow;
  final Color accentDarkShadow;
  final bool isDark;

  /// Alias: DESIGN menyatukan `surface` dengan `base` agar efek timbul menyatu.
  Color get surface => base;

  /// Bidang cekung sekunder di dalam card (field/track tidak pakai ini).
  Color get softBg =>
      isDark ? const Color(0xFF191B28) : const Color(0xFFE3E6F0);

  /// Kompatibilitas: bayangan utama.
  Color get shadow => darkShadow;

  const NeuPalette({
    required this.base,
    required this.lightShadow,
    required this.darkShadow,
    required this.ink,
    required this.muted,
    required this.line,
    required this.grooveLine,
    required this.grooveHighlight,
    required this.primary,
    required this.onPrimary,
    required this.softPrimary,
    required this.softSuccess,
    required this.softWarning,
    required this.softError,
    required this.accentLightShadow,
    required this.accentDarkShadow,
    required this.isDark,
  });

  factory NeuPalette.fromSeed(Brightness brightness, Color accent) {
    final isDark = brightness == Brightness.dark;
    if (isDark) {
      const base = Color(0xFF1E2030);
      // base mendapat tint 2.5% aksen, bayangan tetap netral.
      final tintedBase = Color.lerp(base, accent, 0.025)!;
      final primary = _readableAccent(accent, base, isDark: true);
      return NeuPalette(
        base: tintedBase,
        lightShadow: const Color(0xFF2A2D42).withValues(alpha: 0.78),
        darkShadow: const Color(0xFF12131E).withValues(alpha: 0.90),
        ink: const Color(0xFFEAEAF2),
        muted: const Color(0xFFA8ACC0),
        line: const Color(0xFF2B2E42),
        grooveLine: const Color(0xFF11131D),
        grooveHighlight: const Color(0xFF343850),
        primary: primary,
        onPrimary: _onColor(primary),
        softPrimary: Color.lerp(tintedBase, accent, 0.22)!,
        softSuccess: const Color(0xFF1A3329),
        softWarning: const Color(0xFF3A2C16),
        softError: const Color(0xFF3A1D26),
        accentLightShadow: Color.lerp(primary, tintedBase, 0.55)!,
        accentDarkShadow: Color.lerp(primary, const Color(0xFF000000), 0.55)!,
        isDark: true,
      );
    }

    const base = Color(0xFFEAEBF3);
    final tintedBase = Color.lerp(base, accent, 0.025)!;
    final primary = _readableAccent(accent, tintedBase, isDark: false);
    return NeuPalette(
      base: tintedBase,
      lightShadow: const Color(0xFFFFFFFF).withValues(alpha: 0.90),
      darkShadow: const Color(0xFFC5C8D8).withValues(alpha: 0.85),
      ink: const Color(0xFF17183D),
      muted: const Color(0xFF5F627C),
      line: const Color(0xFFD7DAE8),
      grooveLine: const Color(0xFFC7CBDB),
      grooveHighlight: const Color(0xFFF8F9FD),
      primary: primary,
      onPrimary: _onColor(primary),
      softPrimary: Color.lerp(tintedBase, accent, 0.14)!,
      softSuccess: const Color(0xFFDDF2E8),
      softWarning: const Color(0xFFF7E8D0),
      softError: const Color(0xFFF9DDE3),
      accentLightShadow: Color.lerp(primary, tintedBase, 0.55)!,
      accentDarkShadow: Color.lerp(primary, const Color(0xFF000000), 0.45)!,
      isDark: false,
    );
  }

  /// Aksen user tetap dipakai apa adanya selama teks di atasnya terbaca.
  /// Hanya aksen yang terlalu dekat dengan warna base yang digelapkan/diterangkan
  /// agar label tombol dan ikon tidak hilang.
  static Color _readableAccent(Color accent, Color base, {required bool isDark}) {
    if (_contrast(accent, base) >= 3.0) return accent;
    return isDark
        ? Color.lerp(accent, Colors.white, 0.45)!
        : Color.lerp(accent, Colors.black, 0.40)!;
  }

  static Color _onColor(Color background) {
    return _luminance(background) > 0.42
        ? const Color(0xFF17183D)
        : Colors.white;
  }

  /// Rasio kontras WCAG 2.x.
  static double contrast(Color a, Color b) => _contrast(a, b);

  static double _contrast(Color a, Color b) {
    final l1 = _luminance(a);
    final l2 = _luminance(b);
    final hi = l1 > l2 ? l1 : l2;
    final lo = l1 > l2 ? l2 : l1;
    return (hi + 0.05) / (lo + 0.05);
  }

  static double _luminance(Color c) {
    double channel(double v) =>
        v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  }

  /// Kedalaman extruded (timbul): highlight kiri-atas, bayangan kanan-bawah.
  List<BoxShadow> extrudedShadows({
    double distance = 5,
    double blur = 12,
    Color? accent,
  }) {
    final dark = accent != null
        ? Color.lerp(accent, const Color(0xFF000000), 0.45)!
        : darkShadow;
    final light = accent != null
        ? Color.lerp(accent, Colors.white, isDark ? 0.35 : 0.65)!
        : lightShadow;
    return [
      BoxShadow(color: dark, offset: Offset(distance, distance), blurRadius: blur),
      BoxShadow(color: light, offset: Offset(-distance, -distance), blurRadius: blur),
    ];
  }

  /// Bayangan dalam untuk bidang cekung: digambar sebagai shift berlawanan
  /// dari arah cahaya (gelap di kiri-atas, terang di kanan-bawah).
  List<BoxShadow> insetShadows({double distance = 4, double blur = 8}) {
    return [
      BoxShadow(
        color: darkShadow.withValues(alpha: darkShadow.a * 0.9),
        offset: Offset(-distance, -distance),
        blurRadius: blur,
      ),
      BoxShadow(
        color: lightShadow,
        offset: Offset(distance, distance),
        blurRadius: blur,
      ),
    ];
  }

  BoxDecoration cardDecoration({double radius = 18, Color? color, double depth = 1}) {
    return BoxDecoration(
      color: color ?? base,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: depth == 0 ? const [] : extrudedShadows(distance: 5 * depth, blur: 12),
    );
  }

  @override
  NeuPalette copyWith({
    Color? base,
    Color? lightShadow,
    Color? darkShadow,
    Color? ink,
    Color? muted,
    Color? line,
    Color? grooveLine,
    Color? grooveHighlight,
    Color? primary,
    Color? onPrimary,
    Color? softPrimary,
    Color? softSuccess,
    Color? softWarning,
    Color? softError,
    Color? accentLightShadow,
    Color? accentDarkShadow,
  }) {
    return NeuPalette(
      base: base ?? this.base,
      lightShadow: lightShadow ?? this.lightShadow,
      darkShadow: darkShadow ?? this.darkShadow,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      grooveLine: grooveLine ?? this.grooveLine,
      grooveHighlight: grooveHighlight ?? this.grooveHighlight,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      softPrimary: softPrimary ?? this.softPrimary,
      softSuccess: softSuccess ?? this.softSuccess,
      softWarning: softWarning ?? this.softWarning,
      softError: softError ?? this.softError,
      accentLightShadow: accentLightShadow ?? this.accentLightShadow,
      accentDarkShadow: accentDarkShadow ?? this.accentDarkShadow,
      isDark: isDark,
    );
  }

  @override
  NeuPalette lerp(ThemeExtension<NeuPalette>? other, double t) {
    if (other is! NeuPalette) return this;
    return NeuPalette(
      base: Color.lerp(base, other.base, t)!,
      lightShadow: Color.lerp(lightShadow, other.lightShadow, t)!,
      darkShadow: Color.lerp(darkShadow, other.darkShadow, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      grooveLine: Color.lerp(grooveLine, other.grooveLine, t)!,
      grooveHighlight: Color.lerp(grooveHighlight, other.grooveHighlight, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      softPrimary: Color.lerp(softPrimary, other.softPrimary, t)!,
      softSuccess: Color.lerp(softSuccess, other.softSuccess, t)!,
      softWarning: Color.lerp(softWarning, other.softWarning, t)!,
      softError: Color.lerp(softError, other.softError, t)!,
      accentLightShadow: Color.lerp(accentLightShadow, other.accentLightShadow, t)!,
      accentDarkShadow: Color.lerp(accentDarkShadow, other.accentDarkShadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

class AppTheme {
  // Warna semantik (tetap statis)
  static const Color success = Color(0xFF18B77A);
  static const Color warning = Color(0xFFD98A2B);
  static const Color error = Color(0xFFE54862);
  static const Color tertiary = Color(0xFF3978ED);
  static const Color secondary = Color(0xFF8B5CF6);

  // Fallback primary (jika ada yang masih memanggil AppTheme.primary)
  static const Color primary = Color(0xFF6546E8);

  /// Palet tema aktif untuk BuildContext ini.
  static NeuPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<NeuPalette>();
    if (ext != null) return ext;
    return NeuPalette.fromSeed(
      Theme.of(context).brightness,
      Theme.of(context).colorScheme.primary,
    );
  }

  /// Helper lama yang tersisa di beberapa layar: warna aksen primer.
  static Color accent(BuildContext context) => Theme.of(context).colorScheme.primary;

  /// Helper lama: permukaan card neumorphism.
  static BoxDecoration cardDecoration(
    BuildContext context, {
    double radius = 18,
    Color? color,
  }) {
    return of(context).cardDecoration(radius: radius, color: color);
  }

  static ThemeData lightTheme(Color seedColor) => _build(seedColor, Brightness.light);
  static ThemeData darkTheme(Color seedColor) => _build(seedColor, Brightness.dark);

  static ThemeData _build(Color seedColor, Brightness brightness) {
    final p = NeuPalette.fromSeed(brightness, seedColor);
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      surface: p.base,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      surfaceContainerHighest: p.line,
      surfaceContainerHigh: p.base,
      surfaceContainer: p.base,
      outline: p.line,
      outlineVariant: p.line,
      error: error,
      onError: Colors.white,
      tertiary: tertiary,
      secondary: secondary,
    );

    final baseTextTheme = isDark
        ? GoogleFonts.interTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.interTextTheme();

    final textTheme = baseTextTheme.apply(
      bodyColor: p.ink,
      displayColor: p.ink,
    );

    final radius12 = BorderRadius.circular(12);
    final radius18 = BorderRadius.circular(18);
    final radius22 = BorderRadius.circular(22);

    final fieldBorder = OutlineInputBorder(
      borderRadius: radius12,
      borderSide: BorderSide(color: p.line, width: 1),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.base,
      canvasColor: p.base,
      shadowColor: p.darkShadow,
      textTheme: textTheme,
      extensions: [p],
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: radius18),
        color: p.base,
        margin: EdgeInsets.zero,
        shadowColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: p.base,
        shape: RoundedRectangleBorder(borderRadius: radius22),
        titleTextStyle: GoogleFonts.inter(
          color: p.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: GoogleFonts.inter(color: p.ink, fontSize: 14),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.base,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.base,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          color: p.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: p.ink),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: brightness,
          systemNavigationBarColor: p.base,
          systemNavigationBarDividerColor: p.base,
          systemNavigationBarContrastEnforced: false,
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          disabledBackgroundColor: p.line,
          disabledForegroundColor: p.muted,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: radius12),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          disabledBackgroundColor: p.line,
          disabledForegroundColor: p.muted,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: radius12),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          side: BorderSide(color: p.line),
          shape: RoundedRectangleBorder(borderRadius: radius12),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(borderRadius: radius12),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(borderRadius: radius18),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.base,
        selectedColor: p.softPrimary,
        disabledColor: p.line,
        side: BorderSide.none,
        elevation: 0,
        pressElevation: 0,
        showCheckmark: false,
        labelStyle: GoogleFonts.inter(
          color: p.ink,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: GoogleFonts.inter(
          color: p.primary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
      dividerTheme: DividerThemeData(
        color: p.line,
        thickness: 1,
        space: 1,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.primary,
        unselectedLabelColor: p.muted,
        indicatorColor: Colors.transparent,
        dividerColor: Colors.transparent,
        labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
        unselectedLabelStyle:
            GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF2A2D42) : const Color(0xFF17183D),
        contentTextStyle: GoogleFonts.inter(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // Bidang isian sedikit lebih gelap dari base agar batas field terbaca.
        fillColor: p.softBg,
        hintStyle: TextStyle(color: p.muted),
        labelStyle: TextStyle(color: p.muted),
        floatingLabelStyle: TextStyle(
          color: p.muted,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: p.muted,
        suffixIconColor: p.muted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: p.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: error, width: 1.5),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: p.muted, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.primary : null,
        ),
        checkColor: WidgetStatePropertyAll(p.onPrimary),
      ),
    );
  }
}

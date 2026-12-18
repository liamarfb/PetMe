import 'package:material_ui/material_ui.dart';

import '../widgets/petme_fonts.dart';

/// Palet warna modul katalog (desain 8C, palet Very).
///
/// Dipakai lewat `context.petme`. Nanti kalau palet ini disetujui tim, nilainya
/// tinggal dipindah ke `lib/core/theme/app_theme.dart` milik Anggota 1.
@immutable
class PetMePalette extends ThemeExtension<PetMePalette> {
  const PetMePalette({
    required this.bg,
    required this.card,
    required this.soft,
    required this.line,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accentStrong,
    required this.accentDark,
    required this.accentTint,
    required this.adoption,
    required this.sale,
    required this.photo,
    required this.skeleton,
  });

  /// Latar halaman (krim).
  final Color bg;

  /// Kartu, kolom isian, menu bawah (putih).
  final Color card;

  /// Kotak ikon dan segmented control.
  final Color soft;

  /// Garis tepi tipis.
  final Color line;

  /// Teks utama (coklat tua) dan teks pendukung.
  final Color ink;
  final Color inkMuted;

  /// Oranye: aksen (ikon, hati), tombol utama, teks oranye kecil, latar oranye muda.
  final Color accent;
  final Color accentStrong;
  final Color accentDark;
  final Color accentTint;

  /// Badge ADOPSI (hijau) dan DIJUAL (biru), kontras sesuai PRD.
  final Color adoption;
  final Color sale;

  /// Kotak foto kosong dan kerangka loading.
  final Color photo;
  final Color skeleton;

  // Nama lama, supaya widget yang sudah ada tetap jalan.
  Color get surface => card;
  Color get heart => accent;

  /// Gradasi oranye. Hanya untuk tile kategori yang aktif.
  LinearGradient get accentGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: const [Color(0xFFEC7A3A), Color(0xFFD95F22)],
  );

  /// Bayangan hangat sangat tipis untuk kartu putih.
  List<BoxShadow> get softShadow => [
    BoxShadow(
      color: const Color(0xFF784F28).withValues(alpha: 0.07),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  /// Bayangan oranye tipis untuk tombol dan tile aktif.
  List<BoxShadow> get accentShadow => [
    BoxShadow(
      color: const Color(0xFFD95F22).withValues(alpha: 0.22),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  static const light = PetMePalette(
    bg: Color(0xFFF8F2EB),
    card: Color(0xFFFFFFFF),
    soft: Color(0xFFF1E8DE),
    line: Color(0xFFE9DED2),
    ink: Color(0xFF2B2420),
    inkMuted: Color(0xFF6B6159),
    accent: Color(0xFFE8702F),
    accentStrong: Color(0xFFE5692A),
    accentDark: Color(0xFFB4531F),
    accentTint: Color(0xFFFBE6D6),
    adoption: Color(0xFF2E7D5B),
    sale: Color(0xFF34557F),
    photo: Color(0xFFEDE2D6),
    skeleton: Color(0xFFE9DED2),
  );

  // Mode gelap: arang hangat yang netral (bukan coklat), kartu jelas lebih
  // terang dari latar, garis tepi terlihat, oranye sedikit lebih terang.
  static const dark = PetMePalette(
    bg: Color(0xFF121110),
    card: Color(0xFF1E1C1A),
    soft: Color(0xFF2A2724),
    line: Color(0xFF34302C),
    ink: Color(0xFFF4EFEA),
    inkMuted: Color(0xFFB3AAA1),
    accent: Color(0xFFF28A4E),
    accentStrong: Color(0xFFEA7434),
    accentDark: Color(0xFFF7A673),
    accentTint: Color(0xFF3A2519),
    adoption: Color(0xFF3E9B72),
    sale: Color(0xFF5B80B0),
    photo: Color(0xFF2A2724),
    skeleton: Color(0xFF2E2A27),
  );

  @override
  PetMePalette copyWith() => this;

  @override
  PetMePalette lerp(ThemeExtension<PetMePalette>? other, double t) {
    if (other is! PetMePalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return PetMePalette(
      bg: mix(bg, other.bg),
      card: mix(card, other.card),
      soft: mix(soft, other.soft),
      line: mix(line, other.line),
      ink: mix(ink, other.ink),
      inkMuted: mix(inkMuted, other.inkMuted),
      accent: mix(accent, other.accent),
      accentStrong: mix(accentStrong, other.accentStrong),
      accentDark: mix(accentDark, other.accentDark),
      accentTint: mix(accentTint, other.accentTint),
      adoption: mix(adoption, other.adoption),
      sale: mix(sale, other.sale),
      photo: mix(photo, other.photo),
      skeleton: mix(skeleton, other.skeleton),
    );
  }
}

extension PetMePaletteContext on BuildContext {
  PetMePalette get petme =>
      Theme.of(this).extension<PetMePalette>() ?? PetMePalette.light;
}

/// Tema untuk preview katalog. Font Poppins (dimuat lewat `loadPetMeFonts()`),
/// tanpa package tambahan.
ThemeData buildPetMeTheme(Brightness brightness) {
  final p = brightness == Brightness.light ? PetMePalette.light : PetMePalette.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.accentStrong,
    onPrimary: Colors.white,
    secondary: p.sale,
    onSecondary: Colors.white,
    tertiary: p.adoption,
    onTertiary: Colors.white,
    error: const Color(0xFFC62828),
    onError: Colors.white,
    surface: p.card,
    onSurface: p.ink,
    onSurfaceVariant: p.inkMuted,
    outline: p.line,
    outlineVariant: p.line,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: petMeFontFamily);
  // Poppins tampak lebih besar dari Roboto di ukuran sama, jadi semua teks dikecilkan sedikit.
  final text = _shrinkText(
    // Ukuran bawaan Material 3 digabung dulu, karena textTheme dasar belum punya ukuran.
    Typography.englishLike2021
        .merge(base.textTheme)
        .apply(bodyColor: p.ink, displayColor: p.ink, fontFamily: petMeFontFamily),
    0.93,
  );

  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(
        fontSize: 21,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: -0.4,
      ),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodySmall: text.bodySmall?.copyWith(color: p.inkMuted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accentStrong,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 50),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: petMeFontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accentDark,
        textStyle: const TextStyle(fontFamily: petMeFontFamily, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: const TextStyle(
          fontFamily: petMeFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.accent, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: brightness == Brightness.light ? p.ink : p.card,
      contentTextStyle: TextStyle(
        fontFamily: petMeFontFamily,
        color: brightness == Brightness.light ? Colors.white : p.ink,
        fontSize: 13,
      ),
      actionTextColor: const Color(0xFFF9B48A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.bg,
      showDragHandle: true,
      dragHandleColor: p.line,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
  );
}


/// Mengecilkan setiap gaya teks yang punya ukuran (gaya tanpa ukuran dibiarkan).
TextTheme _shrinkText(TextTheme t, double factor) {
  TextStyle? shrink(TextStyle? style) {
    final size = style?.fontSize;
    return size == null ? style : style!.copyWith(fontSize: size * factor);
  }

  return t.copyWith(
    displayLarge: shrink(t.displayLarge),
    displayMedium: shrink(t.displayMedium),
    displaySmall: shrink(t.displaySmall),
    headlineLarge: shrink(t.headlineLarge),
    headlineMedium: shrink(t.headlineMedium),
    headlineSmall: shrink(t.headlineSmall),
    titleLarge: shrink(t.titleLarge),
    titleMedium: shrink(t.titleMedium),
    titleSmall: shrink(t.titleSmall),
    bodyLarge: shrink(t.bodyLarge),
    bodyMedium: shrink(t.bodyMedium),
    bodySmall: shrink(t.bodySmall),
    labelLarge: shrink(t.labelLarge),
    labelMedium: shrink(t.labelMedium),
    labelSmall: shrink(t.labelSmall),
  );
}

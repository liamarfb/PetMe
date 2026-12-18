import 'package:material_ui/material_ui.dart';

import '../../features/catalog/preview/petme_preview_theme.dart';

/// Token warna semantik tambahan untuk aplikasi PetMe (Adopsi, Jual Beli,
/// Rekber, dan aksen hangat) yang adaptif di Light Mode maupun Dark Mode.
@immutable
class PetMeColors extends ThemeExtension<PetMeColors> {
  const PetMeColors({
    required this.brandAccent,
    required this.warmSurface,
    required this.cardBorder,
    required this.adoptionBadgeBg,
    required this.adoptionBadgeFg,
    required this.saleBadgeBg,
    required this.saleBadgeFg,
    required this.trustBadgeBg,
    required this.trustBadgeFg,
    required this.walletGradientStart,
    required this.walletGradientEnd,
    required this.walletForeground,
  });

  final Color brandAccent;
  final Color warmSurface;
  final Color cardBorder;
  final Color adoptionBadgeBg;
  final Color adoptionBadgeFg;
  final Color saleBadgeBg;
  final Color saleBadgeFg;
  final Color trustBadgeBg;
  final Color trustBadgeFg;
  final Color walletGradientStart;
  final Color walletGradientEnd;
  final Color walletForeground;

  static const PetMeColors light = PetMeColors(
    brandAccent: Color(0xFFF97316),
    warmSurface: Color(0xFFFFF7ED),
    cardBorder: Color(0xFFFED7AA),
    adoptionBadgeBg: Color(0xFFDBEAFE),
    adoptionBadgeFg: Color(0xFF1D4ED8),
    saleBadgeBg: Color(0xFFFFEDD5),
    saleBadgeFg: Color(0xFFC2410C),
    trustBadgeBg: Color(0xFFD1FAE5),
    trustBadgeFg: Color(0xFF047857),
    walletGradientStart: Color(0xFF1E3A8A),
    walletGradientEnd: Color(0xFF2563EB),
    walletForeground: Color(0xFFFFFFFF),
  );

  static const PetMeColors dark = PetMeColors(
    brandAccent: Color(0xFFFB923C),
    warmSurface: Color(0xFF1C1613),
    cardBorder: Color(0xFF443126),
    adoptionBadgeBg: Color(0xFF1E3A8A),
    adoptionBadgeFg: Color(0xFFBFDBFE),
    saleBadgeBg: Color(0xFF431407),
    saleBadgeFg: Color(0xFFFDBA74),
    trustBadgeBg: Color(0xFF064E3B),
    trustBadgeFg: Color(0xFFA7F3D0),
    walletGradientStart: Color(0xFF172554),
    walletGradientEnd: Color(0xFF1D4ED8),
    walletForeground: Color(0xFFF8FAFC),
  );

  @override
  PetMeColors copyWith({
    Color? brandAccent,
    Color? warmSurface,
    Color? cardBorder,
    Color? adoptionBadgeBg,
    Color? adoptionBadgeFg,
    Color? saleBadgeBg,
    Color? saleBadgeFg,
    Color? trustBadgeBg,
    Color? trustBadgeFg,
    Color? walletGradientStart,
    Color? walletGradientEnd,
    Color? walletForeground,
  }) {
    return PetMeColors(
      brandAccent: brandAccent ?? this.brandAccent,
      warmSurface: warmSurface ?? this.warmSurface,
      cardBorder: cardBorder ?? this.cardBorder,
      adoptionBadgeBg: adoptionBadgeBg ?? this.adoptionBadgeBg,
      adoptionBadgeFg: adoptionBadgeFg ?? this.adoptionBadgeFg,
      saleBadgeBg: saleBadgeBg ?? this.saleBadgeBg,
      saleBadgeFg: saleBadgeFg ?? this.saleBadgeFg,
      trustBadgeBg: trustBadgeBg ?? this.trustBadgeBg,
      trustBadgeFg: trustBadgeFg ?? this.trustBadgeFg,
      walletGradientStart: walletGradientStart ?? this.walletGradientStart,
      walletGradientEnd: walletGradientEnd ?? this.walletGradientEnd,
      walletForeground: walletForeground ?? this.walletForeground,
    );
  }

  @override
  PetMeColors lerp(ThemeExtension<PetMeColors>? other, double t) {
    if (other is! PetMeColors) return this;
    return PetMeColors(
      brandAccent: Color.lerp(brandAccent, other.brandAccent, t)!,
      warmSurface: Color.lerp(warmSurface, other.warmSurface, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      adoptionBadgeBg: Color.lerp(adoptionBadgeBg, other.adoptionBadgeBg, t)!,
      adoptionBadgeFg: Color.lerp(adoptionBadgeFg, other.adoptionBadgeFg, t)!,
      saleBadgeBg: Color.lerp(saleBadgeBg, other.saleBadgeBg, t)!,
      saleBadgeFg: Color.lerp(saleBadgeFg, other.saleBadgeFg, t)!,
      trustBadgeBg: Color.lerp(trustBadgeBg, other.trustBadgeBg, t)!,
      trustBadgeFg: Color.lerp(trustBadgeFg, other.trustBadgeFg, t)!,
      walletGradientStart:
          Color.lerp(walletGradientStart, other.walletGradientStart, t)!,
      walletGradientEnd:
          Color.lerp(walletGradientEnd, other.walletGradientEnd, t)!,
      walletForeground:
          Color.lerp(walletForeground, other.walletForeground, t)!,
    );
  }
}

/// Extension praktis untuk membaca [PetMeColors] dari `BuildContext`.
extension PetMeThemeContext on BuildContext {
  PetMeColors get petMeColors =>
      Theme.of(this).extension<PetMeColors>() ?? PetMeColors.light;
}

/// Sistem desain terpusat PetMe (Playful Warm Orange + Trust Blue)
/// dengan ritme spasi 8dp, radius membulat lembut, kontras >= 4.5:1,
/// dan target sentuh >= 48dp.
class AppTheme {
  AppTheme._();

  static const double radiusSm = 12;
  static const double radiusMd = 16;
  static const double radiusLg = 22;

  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFFC2410C),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFFFEDD5),
      onPrimaryContainer: Color(0xFF7C2D12),
      secondary: Color(0xFF2563EB),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFDBEAFE),
      onSecondaryContainer: Color(0xFF1E3A8A),
      tertiary: Color(0xFF047857),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFD1FAE5),
      onTertiaryContainer: Color(0xFF064E3B),
      error: Color(0xFFDC2626),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: Color(0xFF7F1D1D),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF0F172A),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFFFFBF5),
      surfaceContainer: Color(0xFFFFF7ED),
      surfaceContainerHigh: Color(0xFFFFEDD5),
      surfaceContainerHighest: Color(0xFFFED7AA),
      onSurfaceVariant: Color(0xFF475569),
      outline: Color(0xFFCBD5E1),
      outlineVariant: Color(0xFFFED7AA),
      shadow: Color(0x1A0F172A),
      scrim: Color(0x800F172A),
      inverseSurface: Color(0xFF1E293B),
      onInverseSurface: Color(0xFFF8FAFC),
      inversePrimary: Color(0xFFFB923C),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      petMeColors: PetMeColors.light,
      catalogPalette: PetMePalette.light,
      scaffoldBackgroundColor: const Color(0xFFFFF7ED),
      inputFillColor: const Color(0xFFFFFBF5),
    );
  }

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFFB923C),
      onPrimary: Color(0xFF1F120A),
      primaryContainer: Color(0xFF431D0E),
      onPrimaryContainer: Color(0xFFFFEDD5),
      secondary: Color(0xFF60A5FA),
      onSecondary: Color(0xFF0B192C),
      secondaryContainer: Color(0xFF172554),
      onSecondaryContainer: Color(0xFFDBEAFE),
      tertiary: Color(0xFF34D399),
      onTertiary: Color(0xFF052E1F),
      tertiaryContainer: Color(0xFF064E3B),
      onTertiaryContainer: Color(0xFFD1FAE5),
      error: Color(0xFFF87171),
      onError: Color(0xFF3B0A0A),
      errorContainer: Color(0xFF7F1D1D),
      onErrorContainer: Color(0xFFFEE2E2),
      surface: Color(0xFF1E1815),
      onSurface: Color(0xFFF8FAFC),
      surfaceContainerLowest: Color(0xFF14100E),
      surfaceContainerLow: Color(0xFF1C1613),
      surfaceContainer: Color(0xFF241C18),
      surfaceContainerHigh: Color(0xFF2E231E),
      surfaceContainerHighest: Color(0xFF3B2C24),
      onSurfaceVariant: Color(0xFFCBD5E1),
      outline: Color(0xFF64748B),
      outlineVariant: Color(0xFF443126),
      shadow: Color(0x66000000),
      scrim: Color(0xB3000000),
      inverseSurface: Color(0xFFF8FAFC),
      onInverseSurface: Color(0xFF0F172A),
      inversePrimary: Color(0xFFC2410C),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      petMeColors: PetMeColors.dark,
      catalogPalette: PetMePalette.dark,
      scaffoldBackgroundColor: const Color(0xFF14100E),
      inputFillColor: const Color(0xFF241C18),
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required PetMeColors petMeColors,
    required PetMePalette catalogPalette,
    required Color scaffoldBackgroundColor,
    required Color inputFillColor,
  }) {
    final baseTextTheme = ThemeData(
      brightness: colorScheme.brightness,
      useMaterial3: true,
    ).textTheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      extensions: [petMeColors, catalogPalette],
      textTheme: baseTextTheme.copyWith(
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: colorScheme.onSurface,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: colorScheme.onSurface,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          height: 1.45,
          color: colorScheme.onSurface,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          height: 1.45,
          color: colorScheme.onSurface,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          height: 1.4,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: petMeColors.cardBorder, width: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFillColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: petMeColors.cardBorder, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: petMeColors.cardBorder, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: colorScheme.error, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        labelStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: petMeColors.cardBorder, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSm),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color:
                isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color:
                isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      dividerTheme: DividerThemeData(
        color: petMeColors.cardBorder.withValues(alpha: 0.7),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        side: BorderSide.none,
      ),
    );
  }
}

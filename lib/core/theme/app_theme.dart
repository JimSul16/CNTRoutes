import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Tema Material 3 inspirado en Esmeraldas-Routes (radios 18, tarjetas planas,
/// Outfit para títulos e Inter para texto) con paleta de montaña.
class AppTheme {
  AppTheme._();

  static const double radio = 18;

  static ThemeData claro() => _construir(Brightness.light);
  static ThemeData oscuro() => _construir(Brightness.dark);

  static ThemeData _construir(Brightness brillo) {
    final oscuro = brillo == Brightness.dark;
    final esquema = ColorScheme.fromSeed(
      seedColor: AppColors.glaciar,
      brightness: brillo,
      primary: oscuro ? AppColors.glaciarClaro : AppColors.glaciar,
      secondary: AppColors.musgo,
      tertiary: AppColors.rescate,
      error: AppColors.peligro,
      surface: oscuro ? AppColors.cumbre : AppColors.nieve,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: esquema);
    final cuerpo = GoogleFonts.interTextTheme(base.textTheme);
    final titulos = GoogleFonts.outfitTextTheme(base.textTheme);
    final textos = cuerpo.copyWith(
      displayLarge: titulos.displayLarge,
      displayMedium: titulos.displayMedium,
      displaySmall: titulos.displaySmall,
      headlineLarge: titulos.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
      headlineMedium:
          titulos.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
      headlineSmall: titulos.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: titulos.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: titulos.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );

    final forma =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio));

    return base.copyWith(
      textTheme: textos,
      scaffoldBackgroundColor: esquema.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: esquema.onSurface,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: esquema.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        color: oscuro ? esquema.surfaceContainerHigh : Colors.white,
        shape: forma,
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: forma,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          textStyle: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: forma,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: oscuro ? esquema.surfaceContainerHighest : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radio),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: oscuro ? esquema.surfaceContainer : Colors.white,
        indicatorColor: esquema.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}

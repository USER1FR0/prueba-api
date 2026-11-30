import 'package:flutter/material.dart';

/// Tema ejecutivo estilo banca (Mercado Pago / OpenBank): azul marino, azul
/// profesional, grises y blanco. Sin colores "default" de Flutter. Claro y oscuro.
class AppTheme {
  const AppTheme._();

  // Paleta
  static const Color navy = Color(0xFF0D1B2A);       // azul marino (fondo oscuro / textos fuertes)
  static const Color navy2 = Color(0xFF16263B);      // superficie oscura
  static const Color azul = Color(0xFF1E66F5);        // azul profesional (acento / botones)
  static const Color azulClaro = Color(0xFF4C8DFF);  // azul claro
  static const Color grisAzul = Color(0xFF415A77);   // azul-gris
  static const Color grisClaro = Color(0xFFF2F5F9);  // fondo claro
  static const Color gris = Color(0xFF8A97A8);        // texto secundario
  static const Color exito = Color(0xFF1FA463);
  static const Color advertencia = Color(0xFFE08A00);
  static const Color error = Color(0xFFD64545);

  static ThemeData get light => _base(Brightness.light);
  static ThemeData get dark => _base(Brightness.dark);

  static ThemeData _base(Brightness brightness) {
    final esOscuro = brightness == Brightness.dark;
    final fondo = esOscuro ? navy : const Color(0xFFFFFFFF);
    final superficie = esOscuro ? navy2 : Colors.white;
    final onFondo = esOscuro ? Colors.white : navy;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: azul,
      onPrimary: Colors.white,
      secondary: grisAzul,
      onSecondary: Colors.white,
      error: error,
      onError: Colors.white,
      surface: superficie,
      onSurface: onFondo,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
      scaffoldBackgroundColor: fondo,
      textTheme: _texto(esOscuro),
      appBarTheme: AppBarTheme(
        backgroundColor: fondo,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: onFondo, fontSize: 20, fontWeight: FontWeight.w700),
        iconTheme: IconThemeData(color: onFondo),
      ),
      cardTheme: CardThemeData(
        color: superficie,
        elevation: esOscuro ? 0 : 6,
        shadowColor: esOscuro ? Colors.transparent : navy.withValues(alpha: 0.07),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: esOscuro ? Colors.white10 : const Color(0xFFEDF1F7)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: azul,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          elevation: esOscuro ? 0 : 2,
          shadowColor: azul.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: azul,
          side: const BorderSide(color: azul, width: 1.4),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: azul),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: esOscuro ? const Color(0xFF1E3147) : const Color(0xFFF4F7FB),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: TextStyle(color: esOscuro ? gris : grisAzul),
        floatingLabelStyle: const TextStyle(color: azul, fontWeight: FontWeight.w600),
        counterStyle: TextStyle(color: gris, fontSize: 11),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: azul, width: 1.6)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: error, width: 1.4)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: error, width: 1.6)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: superficie,
        indicatorColor: azul.withValues(alpha: 0.14),
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: onFondo),
        ),
        iconTheme: WidgetStateProperty.resolveWith((s) =>
            IconThemeData(color: s.contains(WidgetState.selected) ? azul : gris)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: superficie,
        selectedIconTheme: const IconThemeData(color: azul),
        unselectedIconTheme: IconThemeData(color: gris),
        selectedLabelTextStyle: const TextStyle(color: azul, fontWeight: FontWeight.w600),
        indicatorColor: azul.withValues(alpha: 0.14),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: gris.withValues(alpha: 0.4)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: navy,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
          color: esOscuro ? Colors.white10 : const Color(0xFFE2E8F0), thickness: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: azul),
    );
  }

  static TextTheme _texto(bool esOscuro) {
    final base = esOscuro ? Typography.whiteMountainView : Typography.blackMountainView;
    return base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: base.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

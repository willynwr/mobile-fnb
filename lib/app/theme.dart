import 'package:material_ui/material_ui.dart';

// Warna kedai: hijau pandan sebagai dasar, kuning gula untuk tindakan uang.
const pandan = Color(0xFF0F4C3A);
const pandanDeep = Color(0xFF0A3629);
const gula = Color(0xFFFFB627);
const sambal = Color(0xFFC73E22);
const es = Color(0xFF0E7490);
const karamel = Color(0xFF9A5B00);
const ubi = Color(0xFF6C4A9E);

const ink = Color(0xFF14201B);
const muted = Color(0xFF56655D);
const canvas = Color(0xFFF1F4F0);
const paper = Color(0xFFFFFFFF);
const line = Color(0xFFD5DDD7);

const fontFamily = 'PlusJakartaSans';

/// Angka rata lebar supaya harga mudah dibandingkan.
const figures = [FontFeature.tabularFigures()];

const headline = TextStyle(
  fontSize: 28,
  height: 1.15,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.6,
);

const sectionTitle = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.2,
);

/// Tombol yang berhubungan dengan uang masuk.
final payButtonStyle = FilledButton.styleFrom(
  backgroundColor: gula,
  foregroundColor: ink,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: pandan).copyWith(
    primary: pandan,
    onPrimary: paper,
    primaryContainer: const Color(0xFFD8EBE0),
    onPrimaryContainer: pandanDeep,
    secondaryContainer: const Color(0xFFD8EBE0),
    onSecondaryContainer: pandanDeep,
    surface: paper,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: line,
    error: sambal,
  );
  final button = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );
  const buttonText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w800,
  );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    fontFamily: fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: pandan,
      foregroundColor: paper,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: paper,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor: pandan,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? gula : muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          color: states.contains(WidgetState.selected) ? ink : muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      // Target sentuh besar untuk kasir.
      style: FilledButton.styleFrom(
        minimumSize: const Size(120, 56),
        shape: button,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        backgroundColor: paper,
        foregroundColor: ink,
        side: const BorderSide(color: line),
        shape: button,
        textStyle: buttonText.copyWith(fontSize: 15),
      ),
    ),
    chipTheme: ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? pandan : paper,
      ),
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        fontWeight: FontWeight.w700,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? paper : ink,
        ),
      ),
      checkmarkColor: gula,
      side: const BorderSide(color: line),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: paper,
      border: field(line),
      enabledBorder: field(line),
      focusedBorder: field(pandan, 2),
    ),
  );
}

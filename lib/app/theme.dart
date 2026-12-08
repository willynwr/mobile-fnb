import 'package:material_ui/material_ui.dart';

/// Warna netral; warna peringatan hanya untuk hal yang perlu perhatian.
ThemeData buildTheme() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F5F5B)),
    filledButtonTheme: FilledButtonThemeData(
      // Target sentuh besar untuk kasir.
      style: FilledButton.styleFrom(minimumSize: const Size(120, 52)),
    ),
  );
}

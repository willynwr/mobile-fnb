import 'package:material_ui/material_ui.dart';

// Gaya iOS dengan indigo sebagai warna utama dan koral untuk tombol bayar.
// Nama `biru` dipertahankan: artinya warna utama.
const putih = Color(0xFFFFFFFF);
const latar = Color(0xFFF2F2F7);
const biru = Color(0xFF4F46E5);
const biruTua = Color(0xFF3730A3);
const biruMuda = Color(0xFFEEF0FF);
const koral = Color(0xFFE93A5C);
const garis = Color(0xFFE5E5EA);
const teks = Color(0xFF1C1C1E);
const redup = Color(0xFF6C6C70);
const merah = Color(0xFFD70015);
const jingga = Color(0xFF8F5600);
const jinggaMuda = Color(0xFFFFF2D6);

/// Indigo persis seperti di file logo.
const warnaLogo = Color(0xFF2F1DA0);

const fontFamily = 'Inter';

/// Angka rata lebar supaya harga mudah dibandingkan.
const figures = [FontFeature.tabularFigures()];

const headline = TextStyle(
  fontSize: 26,
  height: 1.15,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.6,
);

const sectionTitle = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.3,
);

RoundedRectangleBorder rounded(
  double radius, [
  BorderSide side = BorderSide.none,
]) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(radius),
  side: side,
);

/// Gaya iOS datar: bayangan hampir tidak terlihat.
const bayang = Color(0x1F000000);

List<BoxShadow> softShadow([double strength = 1]) => const [];

/// Kartu putih tanpa garis di atas latar abu, seperti daftar di iOS.
ShapeDecoration cardDecoration([double radius = 14]) =>
    ShapeDecoration(color: putih, shape: rounded(radius));

/// Tombol yang berhubungan dengan uang masuk.
final payButtonStyle = FilledButton.styleFrom(
  backgroundColor: koral,
  foregroundColor: putih,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: biru).copyWith(
    primary: biru,
    onPrimary: putih,
    primaryContainer: biruMuda,
    onPrimaryContainer: biruTua,
    secondaryContainer: biruMuda,
    onSecondaryContainer: biruTua,
    surface: putih,
    onSurface: teks,
    onSurfaceVariant: redup,
    surfaceContainerLowest: putih,
    surfaceContainerLow: putih,
    surfaceContainer: putih,
    surfaceContainerHigh: putih,
    surfaceContainerHighest: biruMuda,
    outlineVariant: garis,
    error: merah,
  );

  const buttonText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    // Perilaku iOS di semua HP: geser balik, gulir memantul, ikon kembali.
    platform: TargetPlatform.iOS,
    splashFactory: NoSplash.splashFactory,
    fontFamily: fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: latar,
    appBarTheme: const AppBarTheme(
      backgroundColor: latar,
      foregroundColor: biru,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: teks,
      ),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: putih,
      shadowColor: bayang,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
    ),
    cardTheme: CardThemeData(color: putih, elevation: 0, shape: rounded(14)),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: putih,
      indicatorColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? biru : redup,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: fontFamily,
          fontSize: 11,
          color: states.contains(WidgetState.selected) ? biru : redup,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      // Target sentuh besar untuk kasir.
      style: FilledButton.styleFrom(
        minimumSize: const Size(120, 52),
        shape: rounded(14),
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        backgroundColor: putih,
        foregroundColor: biru,
        side: const BorderSide(color: garis),
        shape: rounded(14),
        textStyle: buttonText.copyWith(fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: rounded(12), textStyle: buttonText),
    ),
    chipTheme: ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? biru : putih,
      ),
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        fontWeight: FontWeight.w500,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? putih : teks,
        ),
      ),
      checkmarkColor: putih,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      elevation: 0,
      pressElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: putih,
      border: field(garis),
      enabledBorder: field(garis),
      focusedBorder: field(biru, 2),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: putih,
      shape: rounded(14),
      elevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: putih,
      modalBackgroundColor: putih,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: putih,
      elevation: 3,
      shadowColor: bayang,
      shape: rounded(12),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: teks,
      behavior: SnackBarBehavior.floating,
      shape: rounded(14),
    ),
    dividerTheme: const DividerThemeData(color: garis, thickness: 0.5),
    listTileTheme: const ListTileThemeData(iconColor: redup),
  );
}

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:google_fonts/google_fonts.dart';

/// Satu-satunya palet aplikasi (mode terang). Lihat docs/DESIGN.md.
class APColors {
  static const blue = Color(0xFF1B46E4);
  static const blueSurface = Color(0xFFE4EAFD);
  static const navy = Color(0xFF07104A); // tinta hellens
  static const blueDeep = Color(0xFF0A1F9E); // tepi gradasi poster
  static const blueDark = navy;
  static const blueLight = Color(0xFF3F7BFF);

  static const lime = Color(0xFFB8FF12); // hanya di atas navy/foto
  static const limeDark = Color(0xFF5E9400);
  static const limeLight = Color(0xFFEAF8C4);
  static const onLime = navy;

  static const ink = Color(0xFF07104A);
  static const inkSecondary = Color(0xFF1E2760);
  static const slate = Color(0xFF59607C);
  static const cloud = Color(0xFFEEF1F8);
  static const surface = Colors.white;
  static const line = Color(0xFFDDE2EF);
  static const lineDark = Color(0xFFC3CBE0);

  static const success = Color(0xFF137A3F);
  static const successLight = Color(0xFFE3F5EA);
  static const warning = Color(0xFF9A5B00);
  static const warningLight = Color(0xFFFCF0D9);
  static const danger = Color(0xFFC22338);
  static const dangerLight = Color(0xFFFCE7EA);
  static const info = blue;
  static const star = Color(0xFFE59A00);
}

typedef AP = APColors;

const kCardShadow = [BoxShadow(color: Color(0x1207104A), blurRadius: 14, offset: Offset(0, 5))];

/// Jari-jari sudut.
class APRadius {
  static const card = 24.0;
  static const control = 16.0;
}

/// Huruf hellens: Plus Jakarta Sans rapat dan tebal; Damion hanya untuk satu baris pemanis.
class APText {
  static TextStyle display(double size, {Color color = APColors.ink, FontWeight weight = FontWeight.w800, double height = 1.1}) =>
      GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: -size * .035);
  static TextStyle script(double size, {Color color = Colors.white}) => GoogleFonts.damion(fontSize: size, color: color, height: 1.1);

  static TextStyle get pageTitle => display(24);
  static TextStyle get section => display(19);
  static const title = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: APColors.ink, letterSpacing: -.2);
  static const body = TextStyle(fontSize: 14, height: 1.45, color: APColors.ink);
  static const muted = TextStyle(fontSize: 12.5, height: 1.4, color: APColors.slate);
  static TextStyle get price => display(20, color: APColors.blue);
  static TextStyle get button => GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -.2);
}

ThemeData buildAceTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
  TextStyle jakarta(TextStyle s) => GoogleFonts.plusJakartaSans(textStyle: s);
  final control = RoundedRectangleBorder(borderRadius: BorderRadius.circular(APRadius.control));
  const pill = StadiumBorder();
  final card = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(APRadius.card),
  );
  OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(APRadius.control),
        borderSide: BorderSide(color: c, width: w),
      );
  const big = Size(64, 52);

  return base.copyWith(
    scaffoldBackgroundColor: APColors.cloud,
    canvasColor: APColors.surface,
    cardColor: APColors.surface,
    dividerColor: APColors.line,
    colorScheme: const ColorScheme.light(
      primary: APColors.blue,
      onPrimary: Colors.white,
      primaryContainer: APColors.blueSurface,
      onPrimaryContainer: APColors.blue,
      secondary: APColors.navy,
      onSecondary: Colors.white,
      secondaryContainer: APColors.blueSurface,
      onSecondaryContainer: APColors.blue,
      surface: APColors.surface,
      onSurface: APColors.ink,
      onSurfaceVariant: APColors.slate,
      outline: APColors.lineDark,
      outlineVariant: APColors.line,
      error: APColors.danger,
    ),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(bodyColor: APColors.ink, displayColor: APColors.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: APColors.cloud,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      iconTheme: const IconThemeData(color: APColors.ink, size: 22),
      titleTextStyle: APText.pageTitle,
    ),
    cardTheme: CardThemeData(color: APColors.surface, elevation: 0, margin: EdgeInsets.zero, shape: card, clipBehavior: Clip.antiAlias),
    listTileTheme: ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      iconColor: APColors.ink,
      titleTextStyle: jakarta(APText.title),
      subtitleTextStyle: jakarta(APText.muted),
    ),
    dividerTheme: const DividerThemeData(color: APColors.line, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: big, shape: pill, textStyle: APText.button),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: APColors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(48, 48),
        shape: pill,
        textStyle: APText.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: APColors.blue,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: APColors.lineDark),
        shape: pill,
        textStyle: jakarta(const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: APColors.blue,
        minimumSize: const Size(48, 48),
        textStyle: jakarta(const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: APColors.ink, minimumSize: const Size(48, 48))),
    chipTheme: ChipThemeData(
      backgroundColor: APColors.surface,
      selectedColor: APColors.blue,
      showCheckmark: false,
      side: const BorderSide(color: APColors.line),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      labelStyle: jakarta(const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: APColors.ink)),
      secondaryLabelStyle: jakarta(const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: APColors.surface,
      hintStyle: jakarta(const TextStyle(color: APColors.slate, fontSize: 14)),
      labelStyle: jakarta(const TextStyle(color: APColors.slate)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: field(APColors.line),
      enabledBorder: field(APColors.line),
      focusedBorder: field(APColors.blue, 1.5),
      errorBorder: field(APColors.danger),
      focusedErrorBorder: field(APColors.danger, 1.5),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: APColors.blue,
      unselectedLabelColor: APColors.slate,
      indicatorColor: APColors.blue,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: APColors.line,
      labelStyle: jakarta(const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      unselectedLabelStyle: jakarta(const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? APColors.blue : APColors.lineDark),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: APColors.navy,
      indicatorColor: APColors.lime,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => GoogleFonts.plusJakartaSans(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: s.contains(WidgetState.selected) ? APColors.lime : Colors.white70)),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(size: 22, color: s.contains(WidgetState.selected) ? APColors.onLime : Colors.white70)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: APColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(APRadius.card)),
      titleTextStyle: APText.section,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: APColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: APColors.blue, linearTrackColor: APColors.line),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: APColors.navy,
      contentTextStyle: jakarta(const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      actionTextColor: APColors.lime,
      shape: control,
    ),
  );
}

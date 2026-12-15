import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Bolo's palette, shared with the web app: deep ink on paper, with marigold for emphasis.
class BoloColors {
  static const paper = Color(0xFFF6F7FB);
  static const sheet = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B2459);
  static const inkSoft = Color(0xFF5A6385);
  static const mist = Color(0xFFE3E7F3);
  static const marigold = Color(0xFFF0A202);
  static const marigoldWash = Color(0xFFFDF1D6);
  static const leaf = Color(0xFF1F7A52);
  static const leafWash = Color(0xFFE1F2E9);
  static const redpen = Color(0xFFC7303A);
  static const redpenWash = Color(0xFFFBE5E6);

  static const darkPaper = Color(0xFF11152B);
  static const darkSheet = Color(0xFF1A2040);
  static const darkInk = Color(0xFFE9ECF8);
  static const darkInkSoft = Color(0xFFA6AECB);
  static const darkMist = Color(0xFF2A3157);
}

/// Anek Bangla for interface and Bangla text; Tiro Bangla's serif for English phrases to learn.
TextStyle phraseStyle(BuildContext context, {double size = 18}) =>
    GoogleFonts.tiroBangla(fontSize: size, height: 1.5, color: Theme.of(context).colorScheme.onSurface);

ThemeData boloTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? BoloColors.darkInk : BoloColors.ink,
    onPrimary: dark ? BoloColors.darkPaper : BoloColors.paper,
    secondary: BoloColors.marigold,
    onSecondary: BoloColors.ink,
    error: BoloColors.redpen,
    onError: Colors.white,
    surface: dark ? BoloColors.darkPaper : BoloColors.paper,
    onSurface: dark ? BoloColors.darkInk : BoloColors.ink,
    onSurfaceVariant: dark ? BoloColors.darkInkSoft : BoloColors.inkSoft,
    surfaceContainer: dark ? BoloColors.darkSheet : BoloColors.sheet,
    outlineVariant: dark ? BoloColors.darkMist : BoloColors.mist,
    tertiary: BoloColors.leaf,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, scaffoldBackgroundColor: scheme.surface);
  return base.copyWith(
    textTheme: GoogleFonts.anekBanglaTextTheme(base.textTheme).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
    appBarTheme: AppBarTheme(backgroundColor: scheme.surface, foregroundColor: scheme.onSurface, elevation: 0, scrolledUnderElevation: 0),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainer,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant, width: 1.5),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: BoloColors.marigoldWash,
      labelTextStyle: WidgetStatePropertyAll(GoogleFonts.anekBangla(fontWeight: FontWeight.w600, fontSize: 12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
  );
}

/// Bangla digits for counts and dates, as in the web app.
String bnDigits(Object value) {
  const digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return value.toString().split('').map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)]).join();
}

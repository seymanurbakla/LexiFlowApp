import 'package:material_ui/material_ui.dart';

/// The app's colors in one place: night blue for actions, peach for small highlights.
/// Green and red stay reserved for right and wrong answers.
class Palette {
  const Palette._({
    required this.primary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.highlightText,
    required this.neutralBar,
    required this.background,
    required this.card,
    required this.field,
    required this.text,
    required this.secondaryText,
    required this.divider,
    required this.right,
    required this.wrong,
  });

  final Color primary, primarySoft, onPrimarySoft, highlightText, neutralBar, background, card, field;
  final Color text, secondaryText, divider, right, wrong;
  final Color highlight = const Color(0xFFF58A5B);
  final Color onHighlight = const Color(0xFF2A1208);

  static const light = Palette._(
    primary: Color(0xFF27408B),
    primarySoft: Color(0xFFDCE4F8),
    onPrimarySoft: Color(0xFF27408B),
    highlightText: Color(0xFFB0451A),
    neutralBar: Color(0xFFA3AFCB),
    background: Color(0xFFF2F5FC),
    card: Color(0xFFFFFFFF),
    field: Color(0xFFEDF0F7),
    text: Color(0xFF14161F),
    secondaryText: Color(0xFF62677A),
    divider: Color(0xFFE2E5EE),
    right: Color(0xFF1E8E3E),
    wrong: Color(0xFFD03030),
  );

  static const dark = Palette._(
    primary: Color(0xFF5876DB),
    primarySoft: Color(0xFF222E54),
    onPrimarySoft: Color(0xFFB4C5F8),
    highlightText: Color(0xFFF58A5B),
    neutralBar: Color(0xFF66718F),
    background: Color(0xFF0C101C),
    card: Color(0xFF191F31),
    field: Color(0xFF242B40),
    text: Color(0xFFF2F4FA),
    secondaryText: Color(0xFFA3A9BC),
    divider: Color(0xFF2C344B),
    right: Color(0xFF4CC26B),
    wrong: Color(0xFFFF6B63),
  );

  static Palette of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  final button = RoundedRectangleBorder(borderRadius: BorderRadius.circular(26));
  const buttonText = TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: 0);
  final type = Typography.material2021();
  return ThemeData(
    brightness: brightness,
    // Material spaces letters for Roboto, which looks too wide with the iPhone font.
    typography: type.copyWith(englishLike: type.englishLike.apply(letterSpacingFactor: 0)),
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: brightness,
      primary: p.primary,
      onPrimary: Colors.white,
      surface: p.background,
      onSurface: p.text,
      onSurfaceVariant: p.secondaryText,
      error: p.wrong,
    ),
    scaffoldBackgroundColor: p.background,
    dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.text,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.primarySoft,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.onPrimarySoft : p.secondaryText),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          color: s.contains(WidgetState.selected) ? p.onPrimarySoft : p.secondaryText,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52), shape: button, textStyle: buttonText),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.onPrimarySoft, textStyle: buttonText),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.field,
      isDense: true,
      contentPadding: const EdgeInsets.all(12),
      hintStyle: TextStyle(color: p.secondaryText),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
    ),
  );
}

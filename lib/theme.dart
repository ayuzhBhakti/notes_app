import 'package:flutter/material.dart';

/// The colours of the launcher icon (tool/app_icon/), so the app looks like
/// the thing the user tapped.
const Color kBrandViolet = Color(0xFF7C3AED);
const Color kBrandDeepViolet = Color(0xFF4C1D95);
const Color kBrandAmber = Color(0xFFFBBF24);

/// The icon's background, for the few surfaces that carry the brand.
const LinearGradient kBrandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: <Color>[kBrandViolet, kBrandDeepViolet],
);

const String _fontFamily = 'Poppins';

/// The redesign's colours (the "Ghar AI redesign" artifact, 2026-12-17):
/// a warm paper background, white cards, near-black ink and one violet.
const Color kAppPrimary = Color(0xFF4A2BC2);
const Color kAppPrimarySoft = Color(0xFFEEE9FB);
const Color kAppBackground = Color(0xFFF7F5F1);
const Color kAppInk = Color(0xFF16131F);
const Color kAppMuted = Color(0xFF6B6577);
const Color kAppLine = Color(0xFFE7E2EA);
const Color kAppMarigold = Color(0xFFF2B455);
const Color kAppMarigoldSoft = Color(0xFFFFF3DF);
const Color kAppMarigoldInk = Color(0xFF8A5410);

/// Card and button corners and the main button's height, shared by every
/// screen so the app reads as one thing.
const double kCardRadius = 20;
const double kButtonRadius = 16;
const double kButtonHeight = 56;

/// The colour scheme for [seed]. In light mode the neutral roles are the
/// design's own (paper, white, ink, muted, line) rather than tints of the
/// seed, which made every surface faintly purple.
ColorScheme appColorScheme(Color seed, Brightness brightness) {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    // The default variant mutes the seed to a grey lavender; this one keeps
    // buttons the colour that was asked for.
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );
  if (brightness == Brightness.dark) return scheme;
  return scheme.copyWith(
    primary: seed,
    onPrimary: Colors.white,
    primaryContainer: Color.alphaBlend(seed.withValues(alpha: 0.1), Colors.white),
    onPrimaryContainer: seed,
    secondaryContainer: Color.alphaBlend(seed.withValues(alpha: 0.1), Colors.white),
    onSecondaryContainer: seed,
    surface: kAppBackground,
    onSurface: kAppInk,
    onSurfaceVariant: kAppMuted,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Colors.white,
    surfaceContainerHigh: Colors.white,
    surfaceContainerHighest: const Color(0xFFF1EEF3),
    outline: const Color(0xFFCFC8D6),
    outlineVariant: kAppLine,
    tertiary: kAppMarigoldInk,
    tertiaryContainer: kAppMarigoldSoft,
    onTertiaryContainer: kAppMarigoldInk,
  );
}

/// The app's theme: the home screens use it with [kAppPrimary]; the sign-in
/// and paywall screens (`BrandShell`) with the backend's `theme_color`.
ThemeData buildNotesTheme(Brightness brightness) =>
    buildAppTheme(kAppPrimary, brightness);

ThemeData buildAppTheme(Color seed, Brightness brightness) {
  final ColorScheme colors = appColorScheme(seed, brightness);
  final ThemeData base = ThemeData(
    colorScheme: colors,
    fontFamily: _fontFamily,
  );
  final TextTheme text = base.textTheme;

  final RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(kButtonRadius),
  );
  const TextStyle buttonText = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    // Poppins is wide and tall; one step lighter and tighter than Roboto's
    // defaults keeps headings from shouting.
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w600),
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 15, height: 1.6),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 13.5, height: 1.5),
      labelSmall: text.labelSmall?.copyWith(letterSpacing: 0.2),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      // No titleTextStyle: it would also shrink the large collapsing title on
      // the notes list, which takes its size from the text theme instead.
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      elevation: 3,
      highlightElevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: buttonText,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: buttonShape,
        minimumSize: const Size(64, kButtonHeight),
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        minimumSize: const Size(64, kButtonHeight),
        textStyle: buttonText,
        side: BorderSide(color: colors.outlineVariant, width: 1.5),
        foregroundColor: colors.onSurface,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: buttonText),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 22,
        color: colors.onSurface,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentTextStyle: text.bodyMedium?.copyWith(
        color: colors.onInverseSurface,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colors.outlineVariant.withValues(alpha: 0.6),
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.outlineVariant, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.outlineVariant, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      selectedColor: colors.primaryContainer,
      side: BorderSide(color: colors.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      // No labelStyle: one without a colour made chip text white on white.
      secondarySelectedColor: colors.primaryContainer,
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: colors.primary,
        selectedForegroundColor: colors.onPrimary,
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      indicatorColor: colors.primaryContainer,
      surfaceTintColor: Colors.transparent,
      height: 68,
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
  );
}

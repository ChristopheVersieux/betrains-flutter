import 'package:flutter/material.dart';

/// Visual system of the web (desktop) interface.
///
/// Departure-hall vernacular: ink-blue signage on a cool concourse grey,
/// Belgian signal yellow for the journey you are looking at, red only for
/// delays and cancellations. Type is Barlow, a signage-derived grotesque;
/// its condensed width is used large for station names and times.
abstract final class WebPalette {
  static const ink = Color(0xFF1B2433);
  static const concourse = Color(0xFFE9EDF1);
  static const platform = Color(0xFFFFFFFF);
  static const steel = Color(0xFF5E6B7D);
  static const rail = Color(0xFFC9D1DA);
  static const signal = Color(0xFFFFD23F);
  static const signalSoft = Color(0xFFFFF1BF);
  static const delay = Color(0xFFD62839);

  // Dark variant.
  static const inkDark = Color(0xFFE8ECF2);
  static const concourseDark = Color(0xFF0F1724);
  static const platformDark = Color(0xFF182233);
  static const steelDark = Color(0xFF9AA7B8);
  static const railDark = Color(0xFF2C3950);
  static const delayDark = Color(0xFFFF5A67);
}

/// Colours that depend on brightness, for the web widgets.
class WebColors {
  const WebColors._(this.brightness);

  factory WebColors.of(BuildContext context) =>
      WebColors._(Theme.of(context).brightness);

  final Brightness brightness;
  bool get _dark => brightness == Brightness.dark;

  Color get ink => _dark ? WebPalette.inkDark : WebPalette.ink;
  Color get concourse =>
      _dark ? WebPalette.concourseDark : WebPalette.concourse;
  Color get platform => _dark ? WebPalette.platformDark : WebPalette.platform;
  Color get steel => _dark ? WebPalette.steelDark : WebPalette.steel;
  Color get rail => _dark ? WebPalette.railDark : WebPalette.rail;
  Color get signal => WebPalette.signal;
  Color get signalSoft =>
      _dark ? const Color(0xFF3A3420) : WebPalette.signalSoft;
  Color get delay => _dark ? WebPalette.delayDark : WebPalette.delay;
}

abstract final class WebType {
  static const body = 'Barlow';
  static const condensed = 'BarlowCondensed';
  static const tabular = [FontFeature.tabularFigures()];
}

abstract final class WebTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final c = WebColors._(b);
    final dark = b == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(seedColor: WebPalette.ink, brightness: b).copyWith(
          primary: c.ink,
          onPrimary: dark ? WebPalette.concourseDark : Colors.white,
          primaryContainer: c.signalSoft,
          onPrimaryContainer: dark ? WebPalette.inkDark : WebPalette.ink,
          secondary: c.steel,
          secondaryContainer: dark
              ? const Color(0xFF26324A)
              : const Color(0xFFDCE3EA),
          onSecondaryContainer: c.ink,
          tertiary: dark ? const Color(0xFFFFD23F) : const Color(0xFF7A5C00),
          tertiaryContainer: c.signalSoft,
          onTertiaryContainer: c.ink,
          error: c.delay,
          surface: c.platform,
          onSurface: c.ink,
          onSurfaceVariant: c.steel,
          outline: c.steel,
          outlineVariant: c.rail,
          surfaceContainerLowest: c.platform,
          surfaceContainerLow: dark
              ? const Color(0xFF1B2638)
              : const Color(0xFFF6F8FA),
          surfaceContainer: dark
              ? const Color(0xFF1F2B3F)
              : const Color(0xFFF1F4F7),
          surfaceContainerHigh: dark
              ? const Color(0xFF243146)
              : const Color(0xFFEBEFF3),
          surfaceContainerHighest: dark
              ? const Color(0xFF2A384F)
              : const Color(0xFFE3E8EE),
        );

    TextStyle cond(
      double size,
      FontWeight w, {
      double h = 1.0,
      double ls = 0,
    }) => TextStyle(
      fontFamily: WebType.condensed,
      fontSize: size,
      fontWeight: w,
      height: h,
      letterSpacing: ls,
      fontFeatures: WebType.tabular,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: WebType.body,
      scaffoldBackgroundColor: c.concourse,
      visualDensity: VisualDensity.standard,
    );
    final text = base.textTheme
        .copyWith(
          displayLarge: cond(72, FontWeight.w600, ls: -1),
          displayMedium: cond(56, FontWeight.w600, ls: -0.5),
          displaySmall: cond(40, FontWeight.w600),
          headlineLarge: cond(34, FontWeight.w600, h: 1.1),
          headlineMedium: cond(28, FontWeight.w600, h: 1.15),
          headlineSmall: cond(24, FontWeight.w600, h: 1.2),
          titleLarge: cond(22, FontWeight.w600, h: 1.2),
        )
        .apply(bodyColor: c.ink, displayColor: c.ink);

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: c.concourse,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: cond(30, FontWeight.w600).copyWith(color: c.ink),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: c.platform,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: c.rail),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: WebPalette.signal,
          foregroundColor: WebPalette.ink,
          textStyle: const TextStyle(
            fontFamily: WebType.body,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          side: BorderSide(color: c.rail),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: c.ink,
          selectedForegroundColor: dark
              ? WebPalette.concourseDark
              : Colors.white,
          side: BorderSide(color: c.rail),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.platform,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: c.rail),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: c.rail),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.rail, space: 1, thickness: 1),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(4),
        ),
        textStyle: TextStyle(
          fontFamily: WebType.body,
          color: dark ? WebPalette.concourseDark : Colors.white,
        ),
      ),
    );
  }
}

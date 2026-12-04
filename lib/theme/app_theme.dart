import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

/// "Seed packet": a cool potting-bench grey-green, loam-dark ink, stem
/// green for actions and marigold for signals. Each community's own tint
/// carries the colour; everything else stays flat and quiet.
///
/// Colours are read through [AppColors] so the whole app can switch between
/// the daylight and night palettes at runtime.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.paper,
    required this.surface,
    required this.sunken,
    required this.line,
    required this.ink,
    required this.inkMuted,
    required this.moss,
    required this.onMoss,
    required this.mossDeep,
    required this.sage,
    required this.sageLight,
    required this.powder,
    required this.powderLight,
    required this.powderInk,
    required this.blush,
    required this.blushLight,
    required this.blushInk,
    required this.marigold,
    required this.onMarigold,
    required this.clay,
    required this.shadow,
  });

  final Brightness brightness;
  final Color paper, surface, sunken, line, ink, inkMuted;
  final Color moss, onMoss, mossDeep, sage, sageLight;
  final Color powder, powderLight, powderInk;
  final Color blush, blushLight, blushInk;
  final Color marigold, onMarigold, clay, shadow;

  static const daylight = AppPalette(
    brightness: Brightness.light,
    paper: Color(0xFFE4E9E0), // potting bench
    surface: Color(0xFFF9FAF6), // packet stock
    sunken: Color(0xFFD9E0D4),
    line: Color(0xFFC6D0C2),
    ink: Color(0xFF18211B), // loam
    inkMuted: Color(0xFF526057),
    moss: Color(0xFF2C6A49), // stem
    onMoss: Color(0xFFF9FAF6),
    mossDeep: Color(0xFF173A28),
    sage: Color(0xFFCFE2D3),
    sageLight: Color(0xFFDCE8DD),
    powder: Color(0xFFCAD9E6),
    powderLight: Color(0xFFE2EAF1),
    powderInk: Color(0xFF223F57),
    blush: Color(0xFFF1D3C6),
    blushLight: Color(0xFFF6E4DC),
    blushInk: Color(0xFF5A2A1C),
    marigold: Color(0xFFE3A21A),
    onMarigold: Color(0xFF231904),
    clay: Color(0xFFB0412F),
    shadow: Color(0xFF18211B),
  );

  static const night = AppPalette(
    brightness: Brightness.dark,
    paper: Color(0xFF101A14), // greenhouse after dark
    surface: Color(0xFF18261E),
    sunken: Color(0xFF0B130E),
    line: Color(0xFF2B3D32),
    ink: Color(0xFFE2EAE1),
    inkMuted: Color(0xFF9AAB9F),
    moss: Color(0xFF8ACBA3),
    onMoss: Color(0xFF0C1F14),
    mossDeep: Color(0xFFD5EEDD),
    sage: Color(0xFF24402F),
    sageLight: Color(0xFF1E3428),
    powder: Color(0xFF24394B),
    powderLight: Color(0xFF1C2D3B),
    powderInk: Color(0xFFCFE1F0),
    blush: Color(0xFF4A2C24),
    blushLight: Color(0xFF3A241F),
    blushInk: Color(0xFFF6D9CD),
    marigold: Color(0xFFF0B43C),
    onMarigold: Color(0xFF231904),
    clay: Color(0xFFF08A76),
    shadow: Color(0xFF000000),
  );
}

abstract final class AppColors {
  static AppPalette palette = AppPalette.daylight;
  static bool get isDark => palette.brightness == Brightness.dark;

  // Surfaces
  static Color get paper => palette.paper;
  static Color get surface => palette.surface;
  static Color get sunken => palette.sunken;
  static Color get sand => palette.sunken;
  static Color get line => palette.line;

  // Type
  static Color get ink => palette.ink;
  static Color get inkMuted => palette.inkMuted;

  // Stem green (primary)
  static Color get moss => palette.moss;
  static Color get onMoss => palette.onMoss;
  static Color get mossDeep => palette.mossDeep;
  static Color get mossSoft => palette.sage;
  static Color get sage => palette.sage;
  static Color get sageLight => palette.sageLight;

  // Secondary washes
  static Color get powder => palette.powder;
  static Color get powderLight => palette.powderLight;
  static Color get powderInk => palette.powderInk;
  static Color get blush => palette.blush;
  static Color get blushLight => palette.blushLight;
  static Color get blushInk => palette.blushInk;

  // Signals
  static Color get marigold => palette.marigold;
  static Color get onMarigold => palette.onMarigold;
  static Color get clay => palette.clay;
  static Color get claySoft => palette.blush;

  static Color get shadow => palette.shadow;
}

/// Bricolage Grotesque has width, weight and optical-size axes. Headlines use
/// the condensed, heavy cut, which is where the seed-packet voice comes from.
const appFont = 'Bricolage';

List<FontVariation> fontAxes({double weight = 400, double width = 100}) => [
  FontVariation('wght', weight),
  FontVariation('wdth', width),
];

TextStyle packetType(double size, {Color? color, double weight = 800}) =>
    TextStyle(
      fontFamily: appFont,
      fontSize: size,
      fontWeight: FontWeight.w800,
      fontVariations: fontAxes(weight: weight, width: 75),
      height: 0.95,
      letterSpacing: -0.4,
      color: color ?? AppColors.ink,
    );

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const pill = 999.0;
}

abstract final class AppDecor {
  /// Surfaces sit flat on the bench; only floating chrome (the phone nav)
  /// gets a short, hard shadow.
  static List<BoxShadow> raised([double strength = 1]) => [
    BoxShadow(
      color: AppColors.shadow.withValues(alpha: 0.10 * strength),
      blurRadius: 0,
      offset: Offset(0, 3 * strength),
    ),
  ];

  static BoxDecoration card({Color? color, double radius = AppRadius.lg}) =>
      BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.line),
      );
}

abstract final class AppTheme {
  static ThemeData light() => build(AppPalette.daylight);
  static ThemeData dark() => build(AppPalette.night);

  /// Builds the theme for [palette] and makes it the active [AppColors].
  static ThemeData build(AppPalette palette) {
    AppColors.palette = palette;
    final dark = palette.brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.moss,
          brightness: palette.brightness,
        ).copyWith(
          primary: AppColors.moss,
          onPrimary: AppColors.onMoss,
          primaryContainer: AppColors.sage,
          onPrimaryContainer: AppColors.mossDeep,
          secondary: AppColors.blush,
          onSecondary: AppColors.blushInk,
          tertiary: AppColors.powder,
          onTertiary: AppColors.powderInk,
          error: AppColors.clay,
          surface: AppColors.paper,
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.inkMuted,
          outline: AppColors.line,
          outlineVariant: AppColors.line,
          surfaceTint: Colors.transparent,
          surfaceContainerLowest: AppColors.surface,
          surfaceContainerLow: AppColors.surface,
          surfaceContainer: AppColors.surface,
          surfaceContainerHigh: AppColors.surface,
          surfaceContainerHighest: AppColors.sunken,
        );
    final base = ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      colorScheme: scheme,
    );
    final body = base.textTheme.apply(
      fontFamily: appFont,
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );

    TextStyle display(double size) => packetType(size);

    final text = body.copyWith(
      displaySmall: display(36),
      headlineMedium: display(30),
      headlineSmall: display(24),
      titleLarge: body.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        fontVariations: fontAxes(weight: 720, width: 85),
        letterSpacing: -0.2,
      ),
      titleMedium: body.titleMedium?.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
      ),
      bodyLarge: body.bodyLarge?.copyWith(fontSize: 15.5, height: 1.55),
      bodyMedium: body.bodyMedium?.copyWith(fontSize: 14, height: 1.5),
      bodySmall: body.bodySmall?.copyWith(
        fontSize: 12.5,
        height: 1.4,
        color: AppColors.inkMuted,
      ),
      labelLarge: body.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: body.labelMedium?.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: body.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    );

    OutlineInputBorder field([Color? color, double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: color == null
              ? BorderSide.none
              : BorderSide(color: color, width: width),
        );

    const sharedAxis = SharedAxisPageTransitionsBuilder(
      transitionType: SharedAxisTransitionType.horizontal,
    );

    return base.copyWith(
      brightness: palette.brightness,
      scaffoldBackgroundColor: AppColors.paper,
      canvasColor: AppColors.paper,
      textTheme: text,
      splashFactory: InkRipple.splashFactory,
      splashColor: AppColors.moss.withValues(alpha: dark ? 0.12 : 0.06),
      highlightColor: Colors.transparent,
      dividerTheme: DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.sage,
        indicatorShape: const StadiumBorder(),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.moss,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.sunken,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
        labelStyle: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
        floatingLabelStyle: text.bodyMedium?.copyWith(
          color: AppColors.moss,
          fontWeight: FontWeight.w700,
        ),
        prefixIconColor: AppColors.inkMuted,
        border: field(),
        enabledBorder: field(),
        disabledBorder: field(),
        focusedBorder: field(AppColors.moss),
        errorBorder: field(AppColors.clay, 1),
        focusedErrorBorder: field(AppColors.clay),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          backgroundColor: AppColors.moss,
          foregroundColor: AppColors.onMoss,
          disabledBackgroundColor: AppColors.sunken,
          disabledForegroundColor: AppColors.inkMuted,
          elevation: 0,
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.ink,
          elevation: 0,
          side: BorderSide(color: AppColors.line, width: 1.5),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.moss,
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.moss
              : AppColors.inkMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.sage
              : AppColors.sunken,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.moss,
        foregroundColor: AppColors.onMoss,
        elevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.line,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: sharedAxis,
          TargetPlatform.iOS: sharedAxis,
          TargetPlatform.macOS: sharedAxis,
          TargetPlatform.windows: sharedAxis,
          TargetPlatform.linux: sharedAxis,
          TargetPlatform.fuchsia: sharedAxis,
        },
      ),
    );
  }
}

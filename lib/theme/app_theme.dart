import 'package:flutter/material.dart';

import 'mood.dart';
import 'app_colors.dart';

/// Spacing and shape constants shared by every screen.
abstract final class AppMetrics {
  static const double gutter = 24;
  static const double cardRadius = 24;
  static const double buttonHeight = 52;
}

abstract final class AppTheme {
  /// The light theme. When [mood] is set, the primary colour takes that
  /// mood's accent so the whole app "wears" the day's mood.
  static ThemeData light({Mood? mood}) {
    const c = AppColors.light;
    final primary = mood?.accent ?? c.accent;

    final scheme = ColorScheme.light(
      primary: primary,
      onPrimary: c.surface,
      secondary: c.metal,
      onSecondary: c.ink,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSoft,
      outline: c.hairline,
      outlineVariant: c.hairline,
      error: const Color(0xFFA3242F),
    );

    final text = _textTheme(c);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.paper,
      textTheme: text,
      extensions: const [c],
      splashFactory: NoSplash.splashFactory,
      visualDensity: VisualDensity.compact,
      dividerTheme: DividerThemeData(color: c.hairline, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: c.paper,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMetrics.cardRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppMetrics.buttonHeight),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppMetrics.buttonHeight),
          shape: const StadiumBorder(),
          side: BorderSide(color: primary),
          foregroundColor: primary,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: primary,
        side: BorderSide(color: c.hairline),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: text.labelMedium!.copyWith(color: c.inkSoft, fontSize: 13),
        secondaryLabelStyle: text.labelMedium!.copyWith(
          color: c.surface,
          fontSize: 13,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.paper,
        elevation: 0,
        height: 64,
        indicatorColor: c.tint,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall!.copyWith(
            color: states.contains(WidgetState.selected) ? primary : c.inkFaint,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? primary : c.inkFaint,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        showDragHandle: true,
        dragHandleColor: c.hairline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  /// Serif (Bodoni Moda) for the voice of the app: greetings, titles,
  /// styling lines. Sans (IBM Plex Sans Arabic) for everything you tap or
  /// scan; it covers Latin and Arabic in one family.
  static TextTheme _textTheme(AppColors c) {
    // Both families are bundled with the app, so text is right on the
    // first frame and works offline. Bodoni Moda is a variable font: the
    // weight and optical size are set on its axes.
    TextStyle serif(double size, {double height = 1.15, FontStyle? style}) =>
        TextStyle(
          fontFamily: 'BodoniModa',
          // Bodoni Moda has no Arabic letters; Arabic headlines use Plex.
          fontFamilyFallback: const ['IBMPlexSansArabic'],
          fontSize: size,
          height: height,
          fontWeight: FontWeight.w400,
          fontVariations: [
            const FontVariation('wght', 400),
            FontVariation('opsz', size.clamp(6, 96).toDouble()),
          ],
          fontStyle: style,
          color: c.ink,
        );
    TextStyle sans(
      double size, {
      FontWeight weight = FontWeight.w400,
      double height = 1.4,
      Color? color,
      double? spacing,
    }) => TextStyle(
      fontFamily: 'IBMPlexSansArabic',
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: spacing,
      color: color ?? c.ink,
    );

    return TextTheme(
      displayLarge: serif(40, height: 1.05),
      displayMedium: serif(32, height: 1.1),
      displaySmall: serif(28),
      headlineLarge: serif(26),
      headlineMedium: serif(22, height: 1.2),
      headlineSmall: serif(18, height: 1.25),
      titleLarge: serif(16, height: 1.5, style: FontStyle.italic),
      titleMedium: sans(15, weight: FontWeight.w500),
      titleSmall: sans(14, weight: FontWeight.w500),
      bodyLarge: sans(15),
      bodyMedium: sans(13, color: c.inkSoft),
      bodySmall: sans(12, color: c.inkSoft),
      labelLarge: sans(14, weight: FontWeight.w500, height: 1.2),
      labelMedium: sans(12, weight: FontWeight.w500, height: 1.2),
      labelSmall: sans(11, weight: FontWeight.w500, height: 1.2, spacing: 0.2),
    );
  }
}

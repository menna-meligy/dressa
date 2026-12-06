import 'package:flutter/material.dart';

/// Brand colour tokens. Everything in the app reads colours from here
/// (via `context.colors`) so a dark theme can be added by supplying a
/// second instance.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.paper,
    required this.surface,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.accent,
    required this.tint,
    required this.metal,
    required this.hairline,
  });

  /// Page background: warm paper.
  final Color paper;

  /// Cards and sheets. Garment cut-outs sit on this.
  final Color surface;

  /// Primary text. A soft near-black, never pure black.
  final Color ink;

  /// Supporting text.
  final Color inkSoft;

  /// Captions, inactive icons.
  final Color inkFaint;

  /// Signature brand colour, a fired-clay red. Buttons and brand
  /// moments only. The day's mood can replace it.
  final Color accent;

  /// Small tints: avatar, selected backgrounds.
  final Color tint;

  /// Decorative lines only (rail, hangers, label borders). Never text.
  final Color metal;

  /// Dividers and unselected chip borders.
  final Color hairline;

  static const light = AppColors(
    paper: Color(0xFFF6F3EE),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF1B1A1F),
    inkSoft: Color(0xFF5E5B66),
    inkFaint: Color(0xFF7D7A85),
    accent: Color(0xFFB2452F),
    tint: Color(0xFFF3DDD3),
    metal: Color(0xFFBFA77A),
    hairline: Color(0xFFE8E3DB),
  );

  @override
  AppColors copyWith({
    Color? paper,
    Color? surface,
    Color? ink,
    Color? inkSoft,
    Color? inkFaint,
    Color? accent,
    Color? tint,
    Color? metal,
    Color? hairline,
  }) {
    return AppColors(
      paper: paper ?? this.paper,
      surface: surface ?? this.surface,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      inkFaint: inkFaint ?? this.inkFaint,
      accent: accent ?? this.accent,
      tint: tint ?? this.tint,
      metal: metal ?? this.metal,
      hairline: hairline ?? this.hairline,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      paper: Color.lerp(paper, other.paper, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      metal: Color.lerp(metal, other.metal, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

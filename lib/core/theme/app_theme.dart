import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFF2546A0),
      scaffoldBackgroundColor: const Color(0xFFF4FAFF),
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF1D4ED8),
        secondary: Color(0xFF00A6D6),
        surface: Color(0xEEFFFFFF),
        onSurface: Color(0xFF10213F),
      ),
      textTheme: Typography.blackCupertino.apply(
        bodyColor: const Color(0xFF10213F),
        displayColor: const Color(0xFF10213F),
      ),
      extensions: [
        GlassEffect(
          blur: 20.0,
          opacity: 0.4,
          borderColor: Colors.white.withValues(alpha: 0.5),
        ),
      ],
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: const Color(0xFF00E5FF),
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF00E5FF),
        secondary: Color(0xFF00B8D4),
        surface: Color(0xFF050A10),
        onSurface: Color(0xFFE9FBFF),
      ),
      textTheme: Typography.whiteCupertino.apply(
        bodyColor: const Color(0xFFE9FBFF),
        displayColor: const Color(0xFFE9FBFF),
      ),
      extensions: [
        GlassEffect(
          blur: 25.0,
          opacity: 0.15,
          borderColor: const Color(0xFF00E5FF).withValues(alpha: 0.3),
        ),
      ],
    );
  }
}

class GlassEffect extends ThemeExtension<GlassEffect> {
  final double blur;
  final double opacity;
  final Color borderColor;

  GlassEffect({
    required this.blur,
    required this.opacity,
    required this.borderColor,
  });

  @override
  ThemeExtension<GlassEffect> copyWith({
    double? blur,
    double? opacity,
    Color? borderColor,
  }) {
    return GlassEffect(
      blur: blur ?? this.blur,
      opacity: opacity ?? this.opacity,
      borderColor: borderColor ?? this.borderColor,
    );
  }

  @override
  ThemeExtension<GlassEffect> lerp(
    ThemeExtension<GlassEffect>? other,
    double t,
  ) {
    if (other is! GlassEffect) return this;
    return GlassEffect(
      blur: lerpDouble(blur, other.blur, t) ?? blur,
      opacity: lerpDouble(opacity, other.opacity, t) ?? opacity,
      borderColor: Color.lerp(borderColor, other.borderColor, t) ?? borderColor,
    );
  }

  static double? lerpDouble(double? a, double? b, double t) {
    if (a == null && b == null) return null;
    a ??= 0.0;
    b ??= 0.0;
    return a + (b - a) * t;
  }
}

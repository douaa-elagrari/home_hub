import 'package:flutter/material.dart';

/// Brand palette: deep navy to indigo, with a warm orange accent.
class AppColors {
  const AppColors._();

  // Navy scale
  static const Color navyDeep = Color(0xFF0A1230);
  static const Color navy = Color(0xFF14215A);
  static const Color indigo = Color(0xFF4338CA);

  static const Color primary = Color(0xFF1B2A6B);
  static const Color primaryLight = Color(0xFF6366F1);
  static const Color accent = Color(0xFFFF7A1A);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFDC2626);

  static const Color lightBackground = Color(0xFFF4F6FB);
  static const Color lightSurface = Colors.white;
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  static const Color darkPrimary = Color(0xFFA5B4FC);
  static const Color darkBackground = Color(0xFF070B1A);
  static const Color darkSurface = Color(0xFF111733);
  static const Color darkText = Color(0xFFE2E8F0);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  /// Headers, hero sections and banners.
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [navyDeep, navy, indigo],
    stops: [0, 0.55, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF070B1A), Color(0xFF121B47), Color(0xFF2B2D7A)],
    stops: [0, 0.6, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

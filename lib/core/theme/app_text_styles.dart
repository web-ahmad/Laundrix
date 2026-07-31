// lib/core/theme/app_text_styles.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  AppTextStyles._();

  // Using Google Fonts for Plus Jakarta Sans (no local files needed)
  static TextStyle _base({
    required double size,
    required FontWeight weight,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  // ── Display ────────────────────────────────────────────────────────────────
  static TextStyle get displayLarge => _base(size: 57, weight: FontWeight.w800, letterSpacing: -0.25, height: 1.12);
  static TextStyle get displayMedium => _base(size: 45, weight: FontWeight.w700, height: 1.16);
  static TextStyle get displaySmall => _base(size: 36, weight: FontWeight.w700, height: 1.22);

  // ── Headline ───────────────────────────────────────────────────────────────
  static TextStyle get headlineLarge => _base(size: 32, weight: FontWeight.w700, height: 1.25);
  static TextStyle get headlineMedium => _base(size: 28, weight: FontWeight.w600, height: 1.29);
  static TextStyle get headlineSmall => _base(size: 24, weight: FontWeight.w600, height: 1.33);

  // ── Title ──────────────────────────────────────────────────────────────────
  static TextStyle get titleLarge => _base(size: 22, weight: FontWeight.w600, height: 1.27);
  static TextStyle get titleMedium => _base(size: 16, weight: FontWeight.w600, letterSpacing: 0.15, height: 1.50);
  static TextStyle get titleSmall => _base(size: 14, weight: FontWeight.w600, letterSpacing: 0.1, height: 1.43);

  // ── Body ───────────────────────────────────────────────────────────────────
  static TextStyle get bodyLarge => _base(size: 16, weight: FontWeight.w400, letterSpacing: 0.5, height: 1.50);
  static TextStyle get bodyMedium => _base(size: 14, weight: FontWeight.w400, letterSpacing: 0.25, height: 1.43);
  static TextStyle get bodySmall => _base(size: 12, weight: FontWeight.w400, letterSpacing: 0.4, height: 1.33);

  // ── Label ──────────────────────────────────────────────────────────────────
  static TextStyle get labelLarge => _base(size: 14, weight: FontWeight.w600, letterSpacing: 0.1, height: 1.43);
  static TextStyle get labelMedium => _base(size: 12, weight: FontWeight.w600, letterSpacing: 0.5, height: 1.33);
  static TextStyle get labelSmall => _base(size: 11, weight: FontWeight.w600, letterSpacing: 0.5, height: 1.45);

  // ── App Specific ──────────────────────────────────────────────────────────
  static TextStyle get appBarTitle => _base(size: 18, weight: FontWeight.w700, letterSpacing: -0.3);
  static TextStyle get cardTitle => _base(size: 15, weight: FontWeight.w600);
  static TextStyle get statValue => _base(size: 28, weight: FontWeight.w800, letterSpacing: -0.5);
  static TextStyle get statLabel => _base(size: 12, weight: FontWeight.w500, letterSpacing: 0.3);
  static TextStyle get buttonText => _base(size: 15, weight: FontWeight.w600, letterSpacing: 0.3);
  static TextStyle get orderNumber => _base(size: 13, weight: FontWeight.w700, letterSpacing: 1.2);
  static TextStyle get price => _base(size: 20, weight: FontWeight.w800, letterSpacing: -0.3);
  static TextStyle get badge => _base(size: 10, weight: FontWeight.w700, letterSpacing: 0.5);
}

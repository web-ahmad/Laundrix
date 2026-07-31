// lib/core/theme/app_colors.dart

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Brand Palette ──────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF2563EB);        // Electric Blue
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color secondary = Color(0xFF0F172A);      // Deep Navy
  static const Color accent = Color(0xFFF59E0B);         // Gold
  static const Color accentLight = Color(0xFFFBBF24);

  // ── Status Colors ──────────────────────────────────────────────────────────
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);

  // ── Order Status Colors ────────────────────────────────────────────────────
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusWashing = Color(0xFF3B82F6);
  static const Color statusDrying = Color(0xFF8B5CF6);
  static const Color statusIroning = Color(0xFFEC4899);
  static const Color statusPacking = Color(0xFFEF4444);
  static const Color statusReady = Color(0xFF10B981);
  static const Color statusDelivered = Color(0xFF059669);
  static const Color statusCancelled = Color(0xFF6B7280);

  // ── Membership Tier Colors ─────────────────────────────────────────────────
  static const Color memberSilver = Color(0xFF94A3B8);
  static const Color memberGold = Color(0xFFF59E0B);
  static const Color memberPlatinum = Color(0xFF8B5CF6);

  // ── Light Theme Neutrals ───────────────────────────────────────────────────
  static const Color bgLight = Color(0xFFF8FAFC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceLight2 = Color(0xFFF1F5F9);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color textTertiaryLight = Color(0xFF94A3B8);

  // ── Dark Theme Neutrals ────────────────────────────────────────────────────
  static const Color bgDark = Color(0xFF0A0F1E);
  static const Color surfaceDark = Color(0xFF111827);
  static const Color surfaceDark2 = Color(0xFF1E2535);
  static const Color borderDark = Color(0xFF1E293B);
  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textTertiaryDark = Color(0xFF475569);

  // ── Gradient Presets ───────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
  );

  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF059669)],
  );

  static const LinearGradient darkBgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0A0F1E), Color(0xFF111827)],
  );

  // ── Role Colors ────────────────────────────────────────────────────────────
  static const Color roleSuperAdmin = Color(0xFF7C3AED);
  static const Color roleOwner = Color(0xFF2563EB);
  static const Color roleManager = Color(0xFF059669);
  static const Color roleReception = Color(0xFFEC4899);
  static const Color roleWasher = Color(0xFF3B82F6);
  static const Color roleIronStaff = Color(0xFFF59E0B);
  static const Color rolePackingStaff = Color(0xFF10B981);
  static const Color roleDelivery = Color(0xFFEF4444);
  static const Color roleCustomer = Color(0xFF64748B);

  // Glassmorphism
  static Color glassLight = Colors.white.withValues(alpha: 0.1);
  static Color glassDark = Colors.white.withValues(alpha: 0.05);
}

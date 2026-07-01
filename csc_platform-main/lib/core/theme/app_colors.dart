import 'package:flutter/material.dart';

/// Application color palette
class AppColors {
  AppColors._();

  // Primary Colors - Deep Blue (synced with admin app)
  static const Color primary = Color(0xFF1B3C87);
  static const Color primaryLight = Color(0xFF4A6CB8);
  static const Color primaryDark = Color(0xFF0F2557);

  // Secondary Colors - Orange
  static const Color secondary = Color(0xFFFF9800);
  static const Color secondaryLight = Color(0xFFFFB74D);
  static const Color secondaryDark = Color(0xFFF57C00);

  // Accent Colors - Orange (synced with admin app)
  static const Color accent = Color(0xFFFF9800);
  static const Color accentLight = Color(0xFFFFB74D);
  static const Color accentDark = Color(0xFFF57C00);

  // Status Colors - Modern palette
  static const Color success = Color(0xFF10B981); // Emerald green
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444); // Modern red
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6); // Modern blue
  static const Color infoLight = Color(0xFFDBEAFE);

  // Text Colors
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color textPrimaryDark = Color(0xFFF9FAFB);
  static const Color textSecondaryDark = Color(0xFFD1D5DB);

  // Background Colors - White background (synced with admin app)
  static const Color backgroundLight = Color(0xFFFFFFFF);
  static const Color backgroundDark = Color(0xFF111827);
  static const Color surfaceLight = Color(0xFFF9FAFB);
  static const Color surfaceDark = Color(0xFF1F2937);

  // Border Colors
  static Color borderLight = const Color(0xFFE5E7EB);
  static Color borderDark = const Color(0xFF374151);

  // Role Colors
  static const Color studentRole = Color(0xFF1B3C87);
  static const Color officerRole = Color(0xFFFF9800);
  static const Color guestRole = Color(0xFF64748B); // Slate gray

  // Event Status Colors
  static const Color eventUpcoming = Color(0xFF6366F1); // Indigo
  static const Color eventOngoing = Color(0xFF10B981); // Emerald
  static const Color eventCompleted = Color(0xFF64748B); // Slate
  static const Color eventCancelled = Color(0xFFEF4444); // Red

  // Election Status Colors
  static const Color electionActive = Color(0xFF10B981); // Emerald green
  static const Color electionPending = Color(0xFF8B5CF6); // Violet
  static const Color electionClosed = Color(0xFF64748B); // Slate gray
}

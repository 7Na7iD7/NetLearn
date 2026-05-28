import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primaryDark = Color(0xFF0A0E1A);
  static const Color surfaceDark = Color(0xFF111827);
  static const Color cardDark = Color(0xFF1A2235);
  static const Color accent = Color(0xFF00D4FF);
  static const Color accentSecondary = Color(0xFF7C3AED);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);

  static const Color primaryLight = Color(0xFFF0F4FF);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFF8FAFF);
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF475569);

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: primaryDark,
    colorScheme: const ColorScheme.dark(
      primary: accent,
      secondary: accentSecondary,
      surface: surfaceDark,
      onSurface: textPrimary,
    ),
    textTheme: GoogleFonts.vazirmatnTextTheme(
      ThemeData.dark().textTheme,
    ).copyWith(
      displayLarge: GoogleFonts.vazirmatn(
        color: textPrimary,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: GoogleFonts.vazirmatn(
        color: textPrimary,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: GoogleFonts.vazirmatn(color: textSecondary),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: primaryDark,
      elevation: 0,
      titleTextStyle: GoogleFonts.vazirmatn(
        color: textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: const IconThemeData(color: accent),
    ),
    cardTheme: CardThemeData(
      color: cardDark,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surfaceDark,
      indicatorColor: accent.withOpacity(0.15),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return GoogleFonts.vazirmatn(color: accent, fontSize: 11);
        }
        return GoogleFonts.vazirmatn(color: textSecondary, fontSize: 11);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: accent);
        }
        return const IconThemeData(color: textSecondary);
      }),
    ),
  );

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: primaryLight,
    colorScheme: const ColorScheme.light(
      primary: accentSecondary,
      secondary: accent,
      surface: surfaceLight,
      onSurface: textPrimaryLight,
    ),
    textTheme: GoogleFonts.vazirmatnTextTheme(
      ThemeData.light().textTheme,
    ).copyWith(
      displayLarge: GoogleFonts.vazirmatn(
        color: textPrimaryLight,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: GoogleFonts.vazirmatn(
        color: textPrimaryLight,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: GoogleFonts.vazirmatn(color: textSecondaryLight),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: surfaceLight,
      elevation: 0,
      titleTextStyle: GoogleFonts.vazirmatn(
        color: textPrimaryLight,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: const IconThemeData(color: accentSecondary),
    ),
    cardTheme: CardThemeData(
      color: cardLight,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surfaceLight,
      indicatorColor: accentSecondary.withOpacity(0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return GoogleFonts.vazirmatn(color: accentSecondary, fontSize: 11);
        }
        return GoogleFonts.vazirmatn(color: textSecondaryLight, fontSize: 11);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: accentSecondary);
        }
        return const IconThemeData(color: textSecondaryLight);
      }),
    ),
  );
}
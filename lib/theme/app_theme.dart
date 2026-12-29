import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KmColors {
  static const orange = Color(0xFFF06A0C);
  static const orangeDark = Color(0xFFC4510A);
  static const soft = Color(0xFFFEEEE2);
  static const wash = Color(0xFFF8F5F1);
  static const ink = Color(0xFF1C1917);
  static const ink2 = Color(0xFF57534E);
  static const muted = Color(0xFF8A8178);
  static const line = Color(0xFFEDE8E1);
  static const green = Color(0xFF15803D);
  static const blue = Color(0xFF3F5F7F);
  static const amber = Color(0xFFB45309);
  static const red = Color(0xFFB91C1C);
}

ThemeData buildKmTheme() {
  GoogleFonts.config.allowRuntimeFetching = false;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: KmColors.orange,
      primary: KmColors.orange,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: KmColors.wash,
  );
  return base.copyWith(
    textTheme: GoogleFonts.poppinsTextTheme(base.textTheme)
        .apply(bodyColor: KmColors.ink, displayColor: KmColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: KmColors.wash,
      foregroundColor: KmColors.ink,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: GoogleFonts.poppins(fontSize: 12, color: KmColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDCD5CC)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDCD5CC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KmColors.orange, width: 1.5),
      ),
    ),
  );
}

TextStyle kmTitleStyle({double size = 22}) => GoogleFonts.baloo2(
  fontSize: size,
  fontWeight: FontWeight.w800,
  height: 1.15,
  color: KmColors.ink,
);

TextStyle kmButtonStyle({double size = 14}) => GoogleFonts.baloo2(
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: Colors.white,
);

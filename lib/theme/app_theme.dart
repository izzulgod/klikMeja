import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KmColors {
  static const orange = Color(0xFFE55D08);
  static const orangeDark = Color(0xFFB54505);
  static const soft = Color(0xFFFDEDE2);
  static const wash = Color(0xFFF7F4EF);
  static const espresso = Color(0xFF1F1B18);
  static const peach = Color(0xFFFFB184);
  static const ink = Color(0xFF1C1917);
  static const ink2 = Color(0xFF4B453F);
  static const muted = Color(0xFF685F57);
  static const line = Color(0xFFE8E2D9);
  static const green = Color(0xFF1E6B43);
  static const blue = Color(0xFF2B5B84);
  static const amber = Color(0xFF9A5209);
  static const red = Color(0xFFB42318);
}

class KmRadii {
  static const double card = 16;
  static const double control = 12;
  static const double chip = 10;
  static const double tag = 8;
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

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PremiumTheme {
  static const primaryGreen = Color(0xFF00C853);
  static const secondaryGreen = Color(0xFF69F0AE);
  static const success = Color(0xFF00E676);
  
  static const textPrimary = Color(0xFF1B5E20);
  static const textSecondary = Color(0xFF4CAF50);
  
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.light(
        primary: primaryGreen,
        secondary: secondaryGreen,
      ),
      textTheme: GoogleFonts.interTextTheme(),
    );
  }
}




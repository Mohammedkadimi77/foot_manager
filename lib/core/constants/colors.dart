import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors
  static const Color primary = Color(0xFF0F172A); // Deep Slate
  static const Color secondary = Color(0xFF1E293B); // Muted Slate
  static const Color accent = Color(0xFF10B981); // Emerald
  static const Color accentLight = Color(0xFF34D399); 
  
  // Neutral Colors
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color textBody = Color(0xFF334155);
  static const Color textHeader = Color(0xFF0F172A);
  static const Color border = Color(0xFFE2E8F0);

  // Pitch Specific
  static const Color pitchGreen = Color(0xFF2D5A27); // Realistic Grass Green
  static const Color pitchLines = Color(0x40FFFFFF); // Semi-transparent white
  
  // Glass Effects
  static Color glassWhite(double opacity) => Colors.white.withOpacity(opacity);
  static Color glassBlack(double opacity) => Colors.black.withOpacity(opacity);

  // Gradients
  static const LinearGradient premiumGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF059669)],
  );
}
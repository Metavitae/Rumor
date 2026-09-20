import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'models/business.dart';

/// Design tokens from the approved CD -> CC visual spec (2026-09-15).
/// Dark theme only.
class RumorColors {
  RumorColors._();

  static const ink = Color(0xFF150A20);
  static const surface = Color(0xFF1E0F2C);
  static const surface2 = Color(0xFF2A1539);
  static const border = Color(0xFF3A1E4D);
  static const pink = Color(0xFFFF4FA3);
  static const pinkLight = Color(0xFFFF8FC4);
  static const purple = Color(0xFFA97BFF);
  static const textMuted = Color(0xFFC9B8DA);
  static const textDim = Color(0xFF8B7AA0);
  static const textFaint = Color(0xFF6B5C7D);

  static const green = Color(0xFF3BE08A);
  static const yellow = Color(0xFFFFC93C);
  static const red = Color(0xFFFF3B47);
  static const neutral = Color(0xFF6B5C7D);

  static Color forBadge(BusinessBadge badge) => switch (badge) {
        BusinessBadge.green => green,
        BusinessBadge.yellow => yellow,
        BusinessBadge.red => red,
        BusinessBadge.notEnoughData => neutral,
      };
}

class RumorText {
  RumorText._();

  static TextStyle display(double size, {Color color = Colors.white}) =>
      GoogleFonts.caprasimo(
        fontSize: size,
        height: 1.15,
        letterSpacing: size * -0.015,
        color: color,
      );

  static TextStyle body(
    double size, {
    Color color = Colors.white,
    FontWeight weight = FontWeight.w400,
    double letterSpacing = 0,
  }) =>
      GoogleFonts.figtree(
        fontSize: size,
        height: 1.4,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );
}

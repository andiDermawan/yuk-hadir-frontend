import 'package:flutter/material.dart';

class C {
  static const ink = Color(0xFF1F2418);
  static const muted = Color(0xFF565D4C);
  static const paper = Color(0xFFFBFCF6);
  static const mint = Color(0xFFE2F0BD);
  static const green = Color(0xFF8DB654);
  static const darkGreen = Color(0xFF3F5620);
  static const yellow = Color(0xFFFBE577);
  static const amber = Color(0xFFFFBA18);
  static const orange = Color(0xFFDB5B23);
  static const red = Color(0xFFA23C0E);
  static const line = Color(0xFFE3E8D5);
  static const field = Color(0xFF77806A);
  static const bad = Color(0xFFF6C9B4);
  static const dark = Color(0xFF2B3122);
  static const white = Color(0xFFFFFFFF);
}

ThemeData buildTheme() {
  OutlineInputBorder border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return ThemeData(
    fontFamily: 'Jakarta',
    scaffoldBackgroundColor: C.paper,
    colorScheme: ColorScheme.fromSeed(seedColor: C.green).copyWith(
      primary: C.darkGreen,
      surface: C.paper,
      onSurface: C.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.white,
      isDense: true,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: border(C.field),
      focusedBorder: border(C.darkGreen, 2),
    ),
  );
}

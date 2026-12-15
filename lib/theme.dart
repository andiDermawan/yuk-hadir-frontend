import 'package:flutter/material.dart';

class C {
  static const ink = Color(0xFF1F2418);
  static const inkSoft = Color(0xFF3A4131);
  static const muted = Color(0xFF565D4C);
  static const hint = Color(0xFF8A9180);
  static const paper = Color(0xFFFBFCF6);
  static const mint = Color(0xFFE2F0BD);
  static const mintSoft = Color(0xFFF1F7E0);
  static const green = Color(0xFF8DB654);
  static const darkGreen = Color(0xFF3F5620);
  static const yellow = Color(0xFFFBE577);
  static const amber = Color(0xFFFFBA18);
  static const amberSoft = Color(0xFFFFF5D8);
  static const orange = Color(0xFFDB5B23);
  static const red = Color(0xFFA23C0E);
  static const line = Color(0xFFE3E8D5);
  static const borderSoft = Color(0xFFECEFE1);
  static const field = Color(0xFF77806A);
  static const bad = Color(0xFFF6C9B4);
  static const badSoft = Color(0xFFFDEEE7);
  static const dark = Color(0xFF2B3122);
  static const white = Color(0xFFFFFFFF);
  static const shadow = Color(0x0D1F2418);
}

ThemeData buildTheme() {
  OutlineInputBorder border(Color color, [double width = 1.4]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Jakarta',
    scaffoldBackgroundColor: C.paper,
    colorScheme: ColorScheme.fromSeed(seedColor: C.green).copyWith(
      primary: C.darkGreen,
      secondary: C.amber,
      surface: C.paper,
      onSurface: C.ink,
      error: C.red,
    ),
    dividerTheme: const DividerThemeData(
      color: C.borderSoft,
      thickness: 1,
      space: 1,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? C.darkGreen : C.white,
      ),
      checkColor: WidgetStateProperty.all(C.white),
      side: const BorderSide(color: C.field, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? C.white : C.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? C.darkGreen : C.line,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.dark,
      contentTextStyle: const TextStyle(
        fontFamily: 'Jakarta',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: C.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 4,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.white,
      isDense: true,
      hintStyle: const TextStyle(
        color: C.hint,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: border(C.line, 1.5),
      focusedBorder: border(C.darkGreen, 2),
      errorBorder: border(C.orange, 1.5),
      focusedErrorBorder: border(C.red, 2),
    ),
  );
}

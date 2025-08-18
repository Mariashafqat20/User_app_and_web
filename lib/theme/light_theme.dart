import 'package:stackfood_multivendor/util/app_constants.dart';
import 'package:flutter/material.dart';

ThemeData light = ThemeData(
  fontFamily: AppConstants.fontFamily,
  primaryColor: const Color(0xFF6A35FF), // Vibrant purple
  secondaryHeaderColor: const Color(0x996A35FF), // Lighter translucent purple
  disabledColor: const Color(0xFFA0A5BD), // Soft bluish gray
  brightness: Brightness.light,
  hintColor: const Color(0xFF5E6472), // Keeping original for readability
  cardColor: Colors.white,
  shadowColor: const Color(0xFF6A35FF).withOpacity(0.05), // Subtle purple tint
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: const Color(0xFF6A35FF), // Vibrant purple
    ),
  ),
  colorScheme: const ColorScheme.light(
    primary: Color(0xFF6A35FF),       // Vibrant purple
    tertiary: Color(0xFF3D5AFE),      // Bright blue
    tertiaryContainer: Color(0xFFD0D9FF), // Light blue container
    secondary: Color(0xFF9D4DFF),     // Purple with more pink tone
    surface: Color(0xFFF8F7FF),       // Very light purple-white
    onSurface: Color(0xFF2A2D3B),     // Dark for text contrast
    error: Color(0xFFFF4D6D),         // Vibrant pinkish-red
    onPrimary: Colors.white,          // White text on purple
  ),
  popupMenuTheme: const PopupMenuThemeData(
    color: Colors.white,
    surfaceTintColor: Colors.white,
  ),
  dialogTheme: const DialogThemeData(  // Changed from DialogTheme
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: const Color(0xFF6A35FF), // Vibrant purple
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(500),
    ),
  ),
  bottomAppBarTheme: const BottomAppBarTheme(
    surfaceTintColor: Colors.white,
    height: 60,
    padding: EdgeInsets.symmetric(vertical: 5),
    color: Colors.white,
  ),
  dividerTheme: DividerThemeData(
    color: const Color(0xFFE0E2ED), // Soft bluish divider
    thickness: 0.5,
  ),
  tabBarTheme: const TabBarThemeData(  // Changed from TabBarTheme
    dividerColor: Colors.transparent,
    indicatorColor: Color(0xFF6A35FF), // Purple indicator
    labelColor: Color(0xFF6A35FF),     // Purple selected tab
    unselectedLabelColor: Color(0xFFA0A5BD), // Bluish gray unselected
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
    foregroundColor: Color(0xFF2A2D3B), // Dark text
    shadowColor: Color(0x336A35FF),      // Subtle purple shadow
  ),
);
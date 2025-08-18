import 'package:stackfood_multivendor/util/app_constants.dart';
import 'package:flutter/material.dart';

ThemeData dark = ThemeData(
  fontFamily: AppConstants.fontFamily,
  primaryColor: const Color(0xFF9D6BFF),  // Soft vibrant purple
  secondaryHeaderColor: const Color(0x809D6BFF),  // Translucent purple
  disabledColor: const Color(0xFF6D6D8A),  // Desaturated blue-gray
  brightness: Brightness.dark,
  hintColor: const Color(0xFFA0A5BD),  // Light bluish gray for hints
  cardColor: const Color(0xFF1E1B2C),  // Dark purple-tinged background
  shadowColor: const Color(0xFF9D6BFF).withOpacity(0.05),  // Subtle purple shadow
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: const Color(0xFF9D6BFF)),
  ),
  colorScheme: const ColorScheme.dark(
    primary: Color(0xFF9D6BFF),        // Primary purple
    tertiary: Color(0xFF5A7AFF),       // Bright blue accent
    tertiaryContainer: Color(0xFF1A237A),  // Deep blue container
    secondary: Color(0xFFB47AFF),      // Lighter purple accent
    surface: Color(0xFF121026),        // Deep purple-black
    onSurface: Color(0xFFE0E0FF),      // Light bluish text
    error: Color(0xFFFF5C8D),          // Pinkish error color
    onPrimary: Color(0xFF121026),      // Dark text on purple buttons
  ).copyWith(
    surface: const Color(0xFF121026),  // Dark surface
    error: const Color(0xFFFF5C8D),    // Vibrant error color
  ),
  popupMenuTheme: const PopupMenuThemeData(
    color: Color(0xFF25223D),          // Slightly lighter purple
    surfaceTintColor: Color(0xFF25223D),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: Color(0xFF25223D),
    surfaceTintColor: Color(0xFF25223D),
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: const Color(0xFF9D6BFF),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(500)),
  ),
  bottomAppBarTheme: const BottomAppBarTheme(
    surfaceTintColor: Color(0xFF1A1526),
    height: 60,
    padding: EdgeInsets.symmetric(vertical: 5),
  ),
  dividerTheme: DividerThemeData(
    color: const Color(0xFF6D6D8A).withOpacity(0.4),
    thickness: 0.5,
  ),
  tabBarTheme: const TabBarThemeData(
    dividerColor: Colors.transparent,
    indicatorColor: Color(0xFF9D6BFF),  // Purple indicator
    labelColor: Color(0xFF9D6BFF),      // Selected tab color
    unselectedLabelColor: Color(0xFF6D6D8A),  // Unselected tab color
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF1A1526),
    surfaceTintColor: Color(0xFF1A1526),
    foregroundColor: Color(0xFFE0E0FF),  // Light text
    shadowColor: Color(0x339D6BFF),      // Subtle purple shadow
  ),
);
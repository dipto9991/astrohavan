import 'package:flutter/material.dart';

const kInk = Color(0xFF3A1D00);
const kMuted = Color(0xFF7A5520);
const kMaroon = Color(0xFF8A1C1C);
const kBorder = Color(0xFFF5D373);
const kCream = Color(0xFFFFFAF0);

const kSunGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFE259), Color(0xFFFFB31F), Color(0xFFFF8A1F)],
);

const kPageGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.center,
  colors: [Color(0xFFFFE98A), kCream],
);

const kButtonGradient = LinearGradient(
  colors: [Color(0xFFB3261E), Color(0xFF7A1414)],
);

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFB31F))
        .copyWith(primary: kMaroon, onPrimary: Colors.white, surface: kCream),
    scaffoldBackgroundColor: kCream,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

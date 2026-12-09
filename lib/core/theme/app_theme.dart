import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';

ThemeData get verseKitTheme => ThemeData(
  useMaterial3: true,
  iconButtonTheme: IconButtonThemeData(
    variant: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? StyleVariant.material3Expressive
        : StyleVariant.material3,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    variant: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? StyleVariant.material3Expressive
        : StyleVariant.material3,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xff9ce8d0),
    brightness: Brightness.dark,
    surface: const Color(0xff101924),
  ),
  scaffoldBackgroundColor: const Color(0xff09111a),
  cardTheme: CardThemeData(
    color: const Color(0xff162431),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    border: OutlineInputBorder(),
    filled: true,
  ),
);

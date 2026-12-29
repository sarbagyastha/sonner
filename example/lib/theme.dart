import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The height of the navigation bar on phones.
const navigationBarHeight = 80.0;

final _schemes = <(Color, Brightness), ColorScheme>{};

/// A color scheme grown from [seed]. Schemes are kept, as making one is slow.
ColorScheme schemeFrom(Color seed, Brightness brightness) =>
    _schemes[(seed, brightness)] ??= .fromSeed(
      seedColor: seed,
      brightness: brightness,
    );

/// Material 3 Expressive: emphasized type, and buttons that change shape.
ThemeData expressiveTheme(Color seed, Brightness brightness) {
  final colors = schemeFrom(seed, brightness);
  return ThemeData(
    colorScheme: colors,
    typography: .material2025(
      platform: defaultTargetPlatform,
      colorScheme: colors,
    ),
    scaffoldBackgroundColor: colors.surface,
    filledButtonTheme: const FilledButtonThemeData(
      variant: .material3Expressive,
    ),
    outlinedButtonTheme: const OutlinedButtonThemeData(
      variant: .material3Expressive,
    ),
    textButtonTheme: const TextButtonThemeData(variant: .material3Expressive),
    iconButtonTheme: const IconButtonThemeData(variant: .material3Expressive),
    sliderTheme: SliderThemeData(
      // ignore: deprecated_member_use
      year2023: false,
      tickMarkShape: SliderTickMarkShape.noTickMark,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: navigationBarHeight,
      backgroundColor: colors.surfaceContainer,
    ),
  );
}

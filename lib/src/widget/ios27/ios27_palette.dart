import 'package:flutter/material.dart';

/// Semantic Apple iOS 27 / iPadOS 27 design tokens (Light & Dark).
/// Keeps all chrome, grouped backgrounds, separators, and glass tints neutral
/// like first-party Apple apps, without Material 3 tonal surface tinting.
class IOS27Palette {
  IOS27Palette._();

  // Accent colors
  static const Color appleBlueLight = Color(0xFF007AFF);
  static const Color appleBlueDark = Color(0xFF0A84FF);
  static const Color appleGreenLight = Color(0xFF34C759);
  static const Color appleGreenDark = Color(0xFF30D158);
  static const Color appleRedLight = Color(0xFFFF3B30);
  static const Color appleRedDark = Color(0xFFFF453A);
  static const Color appleOrange = Color(0xFFFF9500);
  static const Color appleYellow = Color(0xFFFFCC00);
  static const Color appleTeal = Color(0xFF30B0C7);
  static const Color appleIndigo = Color(0xFF5856D6);
  static const Color applePurple = Color(0xFFAF52DE);
  static const Color applePink = Color(0xFFFF2D55);
  static const Color appleMint = Color(0xFF00C7BE);
  static const Color appleGray = Color(0xFF8E8E93);

  // Legacy Material 3 purple defaults from upstream JHenTai
  static const int legacyDefaultLightColorValue = 0xFF6750A4;
  static const int legacyDefaultDarkColorValue = 0xFFD0BCFF;

  // Surfaces
  static const Color lightGroupedBackground = Color(0xFFF2F2F7);
  static const Color darkGroupedBackground = Color(0xFF000000);

  static const Color lightCardSurface = Color(0xFFFFFFFF);
  static const Color darkCardSurface = Color(0xFF1C1C1E);

  static const Color lightElevatedSurface = Color(0xFFFFFFFF);
  static const Color darkElevatedSurface = Color(0xFF242426);

  static const Color lightFill = Color(0xFFE5E5EA);
  static const Color darkFill = Color(0xFF2C2C2E);

  static const Color lightSecondaryFill = Color(0xFFEFEFF4);
  static const Color darkSecondaryFill = Color(0xFF1F1F22);

  // Labels
  static const Color lightLabel = Color(0xFF000000);
  static const Color darkLabel = Color(0xFFFFFFFF);

  static const Color lightSecondaryLabel = Color(0x993C3C43);
  static const Color darkSecondaryLabel = Color(0x99EBEBF5);

  static const Color lightTertiaryLabel = Color(0xFF8E8E93);
  static const Color darkTertiaryLabel = Color(0xFF8E8E93);

  // Hairline separators
  static const Color lightSeparator = Color(0x523C3C43);
  static const Color darkSeparator = Color(0x99545458);

  // Concentric iOS 27 radii
  static const double cardRadius = 20.0;
  static const double innerMediaRadius = 14.0;
  static const double pillRadius = 999.0;
  static const double drawerRadius = 28.0;
  static const double dialogRadius = 26.0;

  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color resolveAccent(Color color, Brightness brightness) {
    final int argb = color.toARGB32();
    if (argb == legacyDefaultLightColorValue || argb == legacyDefaultDarkColorValue) {
      return brightness == Brightness.dark ? appleBlueDark : appleBlueLight;
    }
    return color;
  }

  static Color groupedBackground(BuildContext context) =>
      isDark(context) ? darkGroupedBackground : lightGroupedBackground;

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? darkCardSurface : lightCardSurface;

  static Color elevatedSurface(BuildContext context) =>
      isDark(context) ? darkElevatedSurface : lightElevatedSurface;

  static Color fill(BuildContext context) =>
      isDark(context) ? darkFill : lightFill;

  static Color label(BuildContext context) =>
      isDark(context) ? darkLabel : lightLabel;

  static Color secondaryLabel(BuildContext context) =>
      isDark(context) ? darkSecondaryLabel : lightSecondaryLabel;

  static Color tertiaryLabel(BuildContext context) =>
      isDark(context) ? darkTertiaryLabel : lightTertiaryLabel;

  static Color separator(BuildContext context) =>
      isDark(context) ? darkSeparator : lightSeparator;

  static Color appleGreen(BuildContext context) =>
      isDark(context) ? appleGreenDark : appleGreenLight;

  static Color appleRed(BuildContext context) =>
      isDark(context) ? appleRedDark : appleRedLight;

  static Color glassTint(BuildContext context, {bool? isDarkOverride, double? opacity}) {
    final bool dark = isDarkOverride ?? isDark(context);
    if (dark) {
      return const Color(0xFF1E1E22).withValues(alpha: opacity ?? 0.54);
    }
    return const Color(0xFFFFFFFF).withValues(alpha: opacity ?? 0.62);
  }
}

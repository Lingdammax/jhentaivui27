import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';

class ThemeConfig {
  /// Since Flutter 3.35, Material buttons default to the basic arrow cursor on desktop; restore the hand cursor.
  static const WidgetStatePropertyAll<MouseCursor> clickableMouseCursor = WidgetStatePropertyAll(WidgetStateMouseCursor.clickable);

  static ThemeData theme(Color color, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final Color accent = IOS27Palette.resolveAccent(color, brightness);

    final Color surface = isDark ? IOS27Palette.darkGroupedBackground : IOS27Palette.lightGroupedBackground;
    final Color cardSurface = isDark ? IOS27Palette.darkCardSurface : IOS27Palette.lightCardSurface;
    final Color elevatedSurface = isDark ? IOS27Palette.darkElevatedSurface : IOS27Palette.lightElevatedSurface;
    final Color fill = isDark ? IOS27Palette.darkFill : IOS27Palette.lightFill;
    final Color onSurface = isDark ? IOS27Palette.darkLabel : IOS27Palette.lightLabel;
    final Color onSurfaceVariant = isDark ? IOS27Palette.darkSecondaryLabel : IOS27Palette.lightSecondaryLabel;
    final Color outline = isDark ? IOS27Palette.darkTertiaryLabel : IOS27Palette.lightTertiaryLabel;
    final Color separator = isDark ? IOS27Palette.darkSeparator : IOS27Palette.lightSeparator;
    final Color appleGreen = isDark ? IOS27Palette.appleGreenDark : IOS27Palette.appleGreenLight;
    final Color appleRed = isDark ? IOS27Palette.appleRedDark : IOS27Palette.appleRedLight;

    final Color onPrimary = accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;

    // Neutral Apple iOS 27 ColorScheme (eliminates muddy Material 3 tonal surface tinting)
    final ColorScheme colorScheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: onPrimary,
      primaryContainer: accent.withValues(alpha: isDark ? 0.24 : 0.14),
      onPrimaryContainer: accent,
      secondary: accent,
      onSecondary: onPrimary,
      secondaryContainer: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE9E9EE),
      onSecondaryContainer: onSurface,
      tertiary: IOS27Palette.appleTeal,
      onTertiary: Colors.white,
      tertiaryContainer: IOS27Palette.appleTeal.withValues(alpha: isDark ? 0.22 : 0.14),
      onTertiaryContainer: isDark ? Colors.white : IOS27Palette.appleTeal,
      error: appleRed,
      onError: Colors.white,
      errorContainer: appleRed.withValues(alpha: isDark ? 0.24 : 0.14),
      onErrorContainer: appleRed,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerLowest: surface,
      surfaceContainerLow: isDark ? const Color(0xFF141416) : const Color(0xFFF7F7FA),
      surfaceContainer: cardSurface,
      surfaceContainerHigh: elevatedSurface,
      surfaceContainerHighest: fill,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: separator.withValues(alpha: isDark ? 0.55 : 0.35),
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: isDark ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
      onInverseSurface: isDark ? Colors.black : Colors.white,
      inversePrimary: accent,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      platform: TargetPlatform.iOS,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      canvasColor: cardSurface,
      dividerColor: separator.withValues(alpha: isDark ? 0.55 : 0.35),

      // Eliminate Android Material ink ripples globally; keep subtle Apple press highlight
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
      hoverColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),

      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: accent,
        scaffoldBackgroundColor: surface,
        barBackgroundColor: surface.withValues(alpha: isDark ? 0.78 : 0.82),
      ),

      /// Preserve CJK legibility while applying clean Apple SF-style tracking & hierarchy
      textTheme: TextTheme(
        titleLarge: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, letterSpacing: -0.35, color: onSurface),
        titleMedium: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w400, letterSpacing: -0.2, color: onSurface),
        titleSmall: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, letterSpacing: -0.1, color: onSurfaceVariant),
        bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: onSurface),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: onSurface),
        bodySmall: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, color: onSurfaceVariant),
      ),

      // Replace Android back arrows with crisp iOS chevrons across every page
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => Icon(CupertinoIcons.chevron_back, size: 22, color: onSurface),
        closeButtonIconBuilder: (context) => Icon(CupertinoIcons.xmark, size: 20, color: onSurface),
        drawerButtonIconBuilder: (context) => Icon(CupertinoIcons.sidebar_left, size: 21, color: onSurface),
      ),

      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: surface,
        foregroundColor: onSurface,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.35,
          color: onSurface,
        ),
        iconTheme: IconThemeData(color: onSurface, size: 21),
      ),

      navigationBarTheme: const NavigationBarThemeData(
        height: 56,
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),

      cardTheme: CardThemeData(
        color: cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
          side: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.045),
            width: 0.5,
          ),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: elevatedSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 16,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
          side: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.05),
            width: 0.5,
          ),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: elevatedSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: elevatedSurface.withValues(alpha: 0.96),
        surfaceTintColor: Colors.transparent,
        elevation: 14,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: separator.withValues(alpha: isDark ? 0.45 : 0.25),
            width: 0.5,
          ),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: separator.withValues(alpha: isDark ? 0.50 : 0.32),
        thickness: 0.5,
        space: 0.5,
      ),

      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(3),
        radius: const Radius.circular(99),
        crossAxisMargin: 2,
        thumbColor: WidgetStatePropertyAll(
          isDark ? Colors.white.withValues(alpha: 0.24) : Colors.black.withValues(alpha: 0.22),
        ),
      ),

      // Native iOS 27 switch styling for every remaining Switch / SwitchListTile in subpages
      switchTheme: SwitchThemeData(
        mouseCursor: clickableMouseCursor,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackOutlineWidth: const WidgetStatePropertyAll(0),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return appleGreen;
          }
          return isDark ? const Color(0xFF39393D) : const Color(0xFFE9E9EA);
        }),
      ),

      // Sleek iOS 27 slider styling
      sliderTheme: SliderThemeData(
        mouseCursor: clickableMouseCursor,
        trackHeight: 4,
        activeTrackColor: accent,
        inactiveTrackColor: fill,
        thumbColor: Colors.white,
        overlayColor: accent.withValues(alpha: 0.14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11, elevation: 3, pressedElevation: 5),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: elevatedSurface,
        foregroundColor: onSurface,
        elevation: 4,
        shape: const CircleBorder(),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill.withValues(alpha: isDark ? 0.85 : 0.65),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.65), width: 1.2),
        ),
      ),

      textButtonTheme: const TextButtonThemeData(style: ButtonStyle(mouseCursor: clickableMouseCursor)),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          mouseCursor: clickableMouseCursor,
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          mouseCursor: clickableMouseCursor,
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
      ),
      iconButtonTheme: const IconButtonThemeData(style: ButtonStyle(mouseCursor: clickableMouseCursor)),
      listTileTheme: ListTileThemeData(
        mouseCursor: clickableMouseCursor,
        iconColor: onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      checkboxTheme: CheckboxThemeData(
        mouseCursor: clickableMouseCursor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: const RadioThemeData(mouseCursor: clickableMouseCursor),
      tabBarTheme: const TabBarThemeData(
        mouseCursor: clickableMouseCursor,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xE8242428) : const Color(0xEB1C1C1E),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
      ),
    );
  }
}

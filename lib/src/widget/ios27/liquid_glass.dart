import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/pages/home_page.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/setting/style_setting.dart';

import 'ios27_palette.dart';

/// Manages loading of the Impeller Liquid Glass GLSL fragment shader
/// with automatic graceful fallback to hardware BackdropFilter blur
/// on Skia/software backends (e.g. Windows desktop preview).
class LiquidGlassShaderLoader {
  LiquidGlassShaderLoader._();

  static const String _shaderAsset = 'shaders/liquid_glass.frag';
  static ui.FragmentProgram? _program;
  static bool _loadingStarted = false;

  /// Notifies mounted glass surfaces when the compiled shader finishes loading.
  static final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  static Future<void> ensureInitialized() async {
    if (_program != null || _loadingStarted) {
      return;
    }
    _loadingStarted = true;
    try {
      _program = await ui.FragmentProgram.fromAsset(_shaderAsset);
      ready.value = true;
    } catch (_) {
      // Gracefully keep fallback BackdropFilter blur if shader compilation
      // or asset loading is unavailable on the current platform/engine.
      _program = null;
    }
  }

  static ui.ImageFilter buildFilter({
    required double cornerRadiusPx,
    required double blurSigma,
    required double refraction,
    required double chromatic,
    required bool isDark,
    required Color tintColor,
  }) {
    final ui.ImageFilter blurFilter = ui.ImageFilter.blur(
      sigmaX: blurSigma,
      sigmaY: blurSigma,
      tileMode: ui.TileMode.clamp,
    );

    if (ui.ImageFilter.isShaderFilterSupported && _program != null && refraction > 0) {
      final ui.FragmentShader shader = _program!.fragmentShader();
      // Indices 0 & 1 are u_size (injected automatically by Flutter Impeller).
      shader.setFloat(2, cornerRadiusPx);
      shader.setFloat(3, refraction);
      shader.setFloat(4, chromatic);
      shader.setFloat(5, isDark ? 1.0 : 0.0);
      shader.setFloat(6, tintColor.r);
      shader.setFloat(7, tintColor.g);
      shader.setFloat(8, tintColor.b);
      shader.setFloat(9, tintColor.a);

      return ui.ImageFilter.compose(
        outer: ui.ImageFilter.shader(shader),
        inner: blurFilter,
      );
    }

    return blurFilter;
  }
}

/// Core iOS 27 Liquid Glass surface container.
/// Combines Impeller optical refraction + chromatic dispersion shader,
/// frosted Gaussian backdrop blur, multi-stop specular rim lighting,
/// and ambient elevation shadows, isolated in a RepaintBoundary for 120Hz fluidity.
class LiquidGlassContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final BorderRadius? customBorderRadius;
  final double blurSigma;
  final double refraction;
  final double chromatic;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color? tintColor;
  final double? tintOpacity;
  final bool? isDarkOverride;
  final bool showShadow;
  final bool showSpecularRim;
  final AlignmentGeometry? alignment;

  const LiquidGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.customBorderRadius,
    this.blurSigma = 22,
    this.refraction = 13,
    this.chromatic = 1.6,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.tintColor,
    this.tintOpacity,
    this.isDarkOverride,
    this.showShadow = true,
    this.showSpecularRim = true,
    this.alignment,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = isDarkOverride ?? IOS27Palette.isDark(context);
    final BorderRadius resolvedRadius = customBorderRadius ?? BorderRadius.circular(borderRadius);
    final Color effectiveTint = tintColor ?? IOS27Palette.glassTint(context, isDarkOverride: isDark, opacity: tintOpacity);
    final double dpr = MediaQuery.devicePixelRatioOf(context);

    Widget surface = ValueListenableBuilder<bool>(
      valueListenable: LiquidGlassShaderLoader.ready,
      builder: (context, _, childWidget) {
        final bool useShader = ui.ImageFilter.isShaderFilterSupported && LiquidGlassShaderLoader.ready.value && refraction > 0;
        final ui.ImageFilter filter = LiquidGlassShaderLoader.buildFilter(
          cornerRadiusPx: resolvedRadius.topLeft.x * dpr,
          blurSigma: blurSigma,
          refraction: refraction * dpr,
          chromatic: chromatic * dpr,
          isDark: isDark,
          tintColor: effectiveTint,
        );

        return ClipRRect(
          borderRadius: resolvedRadius,
          child: BackdropFilter(
            filter: filter,
            child: CustomPaint(
              foregroundPainter: showSpecularRim
                  ? _LiquidGlassRimPainter(
                      borderRadius: resolvedRadius,
                      isDark: isDark,
                    )
                  : null,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // When shader blends tint directly, only add subtle top specular sheen;
                  // on blur-only fallback, paint the full translucent glass fill + sheen.
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: useShader
                        ? [
                            Colors.white.withValues(alpha: isDark ? 0.08 : 0.24),
                            Colors.transparent,
                            Colors.white.withValues(alpha: isDark ? 0.03 : 0.10),
                          ]
                        : [
                            effectiveTint,
                            effectiveTint.withValues(alpha: math.max(0.0, effectiveTint.a - 0.04)),
                            effectiveTint.withValues(alpha: math.max(0.0, effectiveTint.a - 0.08)),
                          ],
                    stops: const [0.0, 0.52, 1.0],
                  ),
                ),
                child: childWidget,
              ),
            ),
          ),
        );
      },
      child: Container(
        width: width,
        height: height,
        alignment: alignment,
        padding: padding,
        child: child,
      ),
    );

    if (showShadow) {
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: resolvedRadius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
              blurRadius: isDark ? 24 : 20,
              spreadRadius: -4,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: surface,
      );
    }

    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }

    return RepaintBoundary(child: surface);
  }
}

class _LiquidGlassRimPainter extends CustomPainter {
  final BorderRadius borderRadius;
  final bool isDark;

  const _LiquidGlassRimPainter({
    required this.borderRadius,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final Rect rect = Offset.zero & size;
    final RRect outerRRect = borderRadius.toRRect(rect).deflate(0.5);

    // Primary luminous specular rim (bright top-left, soft bottom-right bounce)
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.34),
                Colors.white.withValues(alpha: 0.08),
                Colors.white.withValues(alpha: 0.04),
                Colors.white.withValues(alpha: 0.20),
              ]
            : [
                Colors.white.withValues(alpha: 0.92),
                Colors.white.withValues(alpha: 0.38),
                Colors.black.withValues(alpha: 0.05),
                Colors.white.withValues(alpha: 0.65),
              ],
        stops: const [0.0, 0.35, 0.70, 1.0],
      ).createShader(rect);

    canvas.drawRRect(outerRRect, rimPaint);

    // Ultra-subtle inner bevel line for optical thickness
    final RRect innerRRect = outerRRect.deflate(1.0);
    if (innerRRect.width > 0 && innerRRect.height > 0) {
      final Paint innerPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = Colors.white.withValues(alpha: isDark ? 0.06 : 0.28);
      canvas.drawRRect(innerRRect, innerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius || oldDelegate.isDark != isDark;
  }
}

/// Circular or pill-shaped floating Liquid Glass button with spring press physics.
class LiquidGlassIconButton extends StatefulWidget {
  final Widget icon;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final double size;
  final bool? isDarkOverride;
  final Color? tintColor;
  final String? tooltip;

  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.onLongPress,
    this.size = 38,
    this.isDarkOverride,
    this.tintColor,
    this.tooltip,
  });

  @override
  State<LiquidGlassIconButton> createState() => _LiquidGlassIconButtonState();
}

class _LiquidGlassIconButtonState extends State<LiquidGlassIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    Widget button = MouseRegion(
      cursor: widget.onPressed != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onPressed != null ? (_) => setState(() => _pressed = true) : null,
        onTapUp: widget.onPressed != null
            ? (_) {
                setState(() => _pressed = false);
                HapticFeedback.selectionClick();
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _pressed ? 0.88 : 1.0,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: LiquidGlassContainer(
            width: widget.size,
            height: widget.size,
            borderRadius: widget.size / 2,
            blurSigma: 18,
            refraction: 10,
            chromatic: 1.2,
            isDarkOverride: widget.isDarkOverride,
            tintColor: widget.tintColor,
            alignment: Alignment.center,
            child: IconTheme.merge(
              data: IconThemeData(
                size: widget.size * 0.48,
                color: widget.isDarkOverride == true ? Colors.white : IOS27Palette.label(context),
              ),
              child: widget.icon,
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }

    return Center(widthFactor: 1, heightFactor: 1, child: button);
  }
}

/// Specification for an item in [LiquidGlassFloatingTabBar].
class LiquidGlassTabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const LiquidGlassTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Authentic iOS 27 Floating Liquid Glass Pill TabBar with sliding glass lens capsule.
class LiquidGlassFloatingTabBar extends StatelessWidget {
  final int selectedIndex;
  final List<LiquidGlassTabItem> items;
  final ValueChanged<int> onTap;

  const LiquidGlassFloatingTabBar({
    super.key,
    required this.selectedIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final Color bg = IOS27Palette.groupedBackground(context);
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final double bottomMargin = math.max(bottomInset, 10) + 4;

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 76 + bottomInset,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    bg.withValues(alpha: 0.0),
                    bg.withValues(alpha: 0.42),
                    bg.withValues(alpha: 0.72),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18, bottomMargin),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: LiquidGlassContainer(
                height: 60,
                borderRadius: 30,
                blurSigma: 26,
                refraction: 16,
                chromatic: 1.8,
                padding: const EdgeInsets.all(4),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double itemWidth = constraints.maxWidth / items.length;
                    final double alignX = items.length <= 1 ? 0.0 : -1.0 + (2.0 * selectedIndex / (items.length - 1));

                    return Stack(
                      children: [
                        // Sliding refractive inner glass pill behind active destination
                        AnimatedAlign(
                          alignment: Alignment(alignX, 0),
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          child: Container(
                            width: itemWidth,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: isDark
                                    ? [
                                        accent.withValues(alpha: 0.24),
                                        accent.withValues(alpha: 0.14),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.92),
                                        Colors.white.withValues(alpha: 0.72),
                                      ],
                              ),
                              border: Border.all(
                                color: isDark
                                    ? Color.lerp(accent, Colors.white, 0.35)!.withValues(alpha: 0.40)
                                    : Colors.white.withValues(alpha: 0.85),
                                width: 0.75,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Interactive destinations
                        Row(
                          children: List.generate(items.length, (index) {
                            final LiquidGlassTabItem item = items[index];
                            final bool selected = index == selectedIndex;
                            final Color itemColor = selected
                                ? (isDark ? Color.lerp(accent, Colors.white, 0.18)! : accent)
                                : (isDark ? Colors.white.withValues(alpha: 0.72) : Colors.black.withValues(alpha: 0.62));

                            return Expanded(
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onTap(index);
                                  },
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AnimatedScale(
                                        scale: selected ? 1.08 : 0.96,
                                        duration: const Duration(milliseconds: 200),
                                        curve: Curves.easeOutBack,
                                        child: Icon(
                                          selected ? item.activeIcon : item.icon,
                                          size: 22,
                                          color: itemColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          height: 1.1,
                                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                          color: itemColor,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Translucent iOS 27 navigation bar with optional Liquid Glass buttons.
class LiquidGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool automaticallyImplyLeading;
  final double height;
  final bool centerTitle;

  const LiquidGlassAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.automaticallyImplyLeading = true,
    this.height = 52,
    this.centerTitle = true,
  });

  static final Expando<bool> _rightColumnRootCache = Expando<bool>('liquidGlassRightColumnRoot');

  /// Determines whether the current route should automatically imply a back button.
  /// Hides the redundant '<' back button on first-level split-view right-column root pages
  /// whose stack entry sits directly above [Routes.blank].
  static bool shouldImplyBackButton(BuildContext context) {
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route == null || !route.canPop) {
      return false;
    }

    final NavigatorState? navigator = Navigator.maybeOf(context);
    if (navigator == null || !navigator.canPop()) {
      return false;
    }

    if (!styleSetting.isInMobileLayout) {
      final NavigatorState? rightNav = Get.keys[right]?.currentState;
      final NavigatorState? rightV2Nav = Get.keys[rightV2]?.currentState;
      final bool isInRightColumn = (rightNav != null && identical(navigator, rightNav)) ||
          (rightV2Nav != null && identical(navigator, rightV2Nav));

      if (isInRightColumn) {
        bool? isRoot = _rightColumnRootCache[route];
        if (isRoot == null) {
          isRoot = rightRouting.previous == Routes.blank;
          if (route.isCurrent) {
            _rightColumnRootCache[route] = isRoot;
          }
        }
        if (isRoot) {
          return false;
        }
      }
    }

    return true;
  }

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final bool canPop = shouldImplyBackButton(context);

    Widget? resolvedLeading = leading;
    if (resolvedLeading == null && automaticallyImplyLeading && canPop) {
      resolvedLeading = LiquidGlassIconButton(
        size: 36,
        icon: const Icon(CupertinoIcons.chevron_back, size: 19),
        onPressed: () => Navigator.of(context).maybePop(),
      );
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(
            color: IOS27Palette.groupedBackground(context).withValues(alpha: isDark ? 0.50 : 0.65),
            border: Border(
              bottom: BorderSide(
                color: IOS27Palette.separator(context).withValues(alpha: 0.35),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: NavigationToolbar(
                  centerMiddle: centerTitle,
                  middleSpacing: 12,
                  leading: resolvedLeading == null ? null : Center(widthFactor: 1, child: resolvedLeading),
                  middle: title == null
                      ? null
                      : DefaultTextStyle.merge(
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.35,
                            color: IOS27Palette.label(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          child: title!,
                        ),
                  trailing: actions == null || actions!.isEmpty
                      ? null
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < actions!.length; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              actions![i],
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

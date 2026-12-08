import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

/// iPadOS 27 / macOS 27 style ambient empty detail pane replacing the legacy giant grey "J".
class BlankPage extends StatelessWidget {
  const BlankPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return Material(
      color: IOS27Palette.groupedBackground(context),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle ambient radial glow so the Liquid Glass emblem catches soft light
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -0.12),
                radius: 0.78,
                colors: isDark
                    ? [
                        accent.withValues(alpha: 0.14),
                        IOS27Palette.appleIndigo.withValues(alpha: 0.05),
                        Colors.transparent,
                      ]
                    : [
                        accent.withValues(alpha: 0.08),
                        IOS27Palette.appleTeal.withValues(alpha: 0.04),
                        Colors.transparent,
                      ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LiquidGlassContainer(
                  width: 96,
                  height: 96,
                  borderRadius: 28,
                  blurSigma: 24,
                  refraction: 14,
                  chromatic: 1.8,
                  alignment: Alignment.center,
                  child: ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent,
                        Color.lerp(accent, IOS27Palette.appleIndigo, 0.45)!,
                      ],
                    ).createShader(bounds),
                    child: const Text(
                      'J',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.5,
                        height: 1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'JHenTai',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                    color: IOS27Palette.label(context).withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.sparkles,
                      size: 13,
                      color: IOS27Palette.secondaryLabel(context),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'iOS 27 Liquid Glass',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.1,
                        color: IOS27Palette.secondaryLabel(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/service/frame_rate_service.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

class SettingFrameRatePage extends StatefulWidget {
  const SettingFrameRatePage({super.key});

  @override
  State<SettingFrameRatePage> createState() => _SettingFrameRatePageState();
}

class _SettingFrameRatePageState extends State<SettingFrameRatePage> {
  String? _selection = frameRateService.selection;
  DisplayMode? _activeMode;

  @override
  void initState() {
    super.initState();
    _loadActiveMode();
  }

  Future<void> _loadActiveMode() async {
    try {
      DisplayMode mode = await FlutterDisplayMode.active;
      if (mounted) {
        setState(() => _activeMode = mode);
      }
    } catch (_) {
      // active mode is best-effort info; ignore failures
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<DisplayMode> rateModes = frameRateService.distinctRateModes;
    final bool isDark = IOS27Palette.isDark(context);
    final Color dangerColor = IOS27Palette.appleRed(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('refreshRate'.tr)),
      body: Builder(
        builder: (context) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
              children: [
                IOS27GroupedSection(
                  footer: 'refreshRateHint'.tr,
                  children: [
                    IOS27NavigationTile(
                      leading: const IOS27IconBadge(
                        icon: CupertinoIcons.speedometer,
                        color: IOS27Palette.appleBlueLight,
                      ),
                      title: 'refreshRateCurrent'.tr,
                      trailingText: _activeMode != null
                          ? '${_activeMode!.refreshRate.round()} Hz (${_activeMode!.width}x${_activeMode!.height})'
                          : '...',
                      showChevron: false,
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: dangerColor.withValues(alpha: isDark ? 0.16 : 0.10),
                      borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
                      border: Border.all(
                        color: dangerColor.withValues(alpha: isDark ? 0.34 : 0.24),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            CupertinoIcons.exclamationmark_triangle_fill,
                            size: 18,
                            color: dangerColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'refreshRateSecurityHint'.tr,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: isDark ? Colors.white.withValues(alpha: 0.90) : dangerColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (rateModes.isNotEmpty)
                  IOS27GroupedSection(
                    children: [
                      for (DisplayMode mode in rateModes)
                        _buildOption(
                          context,
                          value: mode.id.toString(),
                          title: '${mode.refreshRate.round()} Hz',
                          subtitle: '${mode.width}x${mode.height}',
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOption(
    BuildContext context, {
    required String value,
    required String title,
    String? subtitle,
  }) {
    final bool selected = _selection == value;
    return IOS27NavigationTile(
      title: title,
      subtitle: subtitle,
      showChevron: false,
      trailing: selected
          ? Icon(
              CupertinoIcons.checkmark_alt,
              size: 20,
              color: Theme.of(context).colorScheme.primary,
            )
          : null,
      onTap: () {
        if (selected) {
          return;
        }
        setState(() => _selection = value);
        frameRateService.setSelection(value);
        // the system may switch the actual mode with a short delay
        Future.delayed(const Duration(milliseconds: 200), _loadActiveMode);
      },
    );
  }
}

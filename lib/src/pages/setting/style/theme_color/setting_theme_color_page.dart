import 'dart:math' as math;

import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/theme_config.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/extension/get_logic_extension.dart';
import 'package:jhentai/src/pages/setting/style/theme_color/preview_page/detail_preview_page.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

class SettingThemeColorPage extends StatefulWidget {
  const SettingThemeColorPage({Key? key}) : super(key: key);

  @override
  State<SettingThemeColorPage> createState() => _SettingThemeColorPageState();
}

class _SettingThemeColorPageState extends State<SettingThemeColorPage> {
  Brightness selectedBrightness = styleSetting.currentBrightness();

  @override
  Widget build(BuildContext context) {
    ThemeData previewThemeData = selectedBrightness == Brightness.light
        ? ThemeConfig.theme(styleSetting.lightThemeColor.value, Brightness.light)
        : ThemeConfig.theme(styleSetting.darkThemeColor.value, Brightness.dark);

    return Theme(
      data: previewThemeData,
      child: Builder(
        builder: (themedContext) => Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: IOS27Palette.groupedBackground(themedContext),
          appBar: LiquidGlassAppBar(title: Text('preview'.tr)),
          body: Builder(
            builder: (bodyContext) {
              final double topPadding = MediaQuery.paddingOf(bodyContext).top;
              final double bottomInset = MediaQuery.paddingOf(bodyContext).bottom;

              return Stack(
                children: [
                  Positioned.fill(
                    child: SafeArea(
                      top: false,
                      bottom: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: _IOS27DetailPreviewBody(
                            topPadding: topPadding,
                            bottomPadding: bottomInset + 132,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: bottomInset + 112,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              IOS27Palette.groupedBackground(bodyContext).withValues(alpha: 0.0),
                              IOS27Palette.groupedBackground(bodyContext).withValues(alpha: 0.78),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: math.max(bottomInset, 12) + 4,
                    child: _buildFloatingBottomBar(bodyContext),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingBottomBar(BuildContext context) {
    final bool isLight = selectedBrightness == Brightness.light;
    final Color currentColor = isLight ? styleSetting.lightThemeColor.value : styleSetting.darkThemeColor.value;
    final Color effectiveColor = IOS27Palette.resolveAccent(currentColor, selectedBrightness);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: LiquidGlassContainer(
          borderRadius: 28,
          blurSigma: 26,
          refraction: 16,
          chromatic: 1.8,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => selectedBrightness = isLight ? Brightness.dark : Brightness.light);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isLight ? CupertinoIcons.sun_max_fill : CupertinoIcons.moon_fill,
                                size: 20,
                                color: isLight ? IOS27Palette.appleOrange : IOS27Palette.appleIndigo,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  isLight ? 'light'.tr : 'dark'.tr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: IOS27Palette.label(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 0.5,
                    height: 24,
                    color: IOS27Palette.separator(context).withValues(alpha: 0.45),
                  ),
                  Expanded(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _pickColor,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: effectiveColor,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: isLight ? 0.9 : 0.75),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: effectiveColor.withValues(alpha: 0.35),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'themeColor'.tr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: IOS27Palette.label(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'themeColorSettingHint'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: IOS27Palette.secondaryLabel(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickColor() async {
    HapticFeedback.selectionClick();
    Color? newColor = await Get.dialog(
      _ColorSettingDialog(
        initialColor: selectedBrightness == Brightness.light ? styleSetting.lightThemeColor.value : styleSetting.darkThemeColor.value,
        resetColor: selectedBrightness == Brightness.light ? UIConfig.defaultLightThemeColor : UIConfig.defaultDarkThemeColor,
      ),
    );

    if (newColor == null) {
      return;
    }

    if (selectedBrightness == Brightness.light) {
      styleSetting.saveLightThemeColor(newColor);
      Get.rootController.theme = ThemeConfig.theme(styleSetting.lightThemeColor.value, Brightness.light);
    } else {
      styleSetting.saveDarkThemeColor(newColor);
      Get.rootController.darkTheme = ThemeConfig.theme(styleSetting.darkThemeColor.value, Brightness.dark);
    }

    if (selectedBrightness == styleSetting.currentBrightness()) {
      Get.rootController.updateSafely();
    }

    setState(() {});
    toast('success'.tr);
  }
}

class _IOS27DetailPreviewBody extends DetailPreviewPage {
  final double topPadding;
  final double bottomPadding;

  _IOS27DetailPreviewBody({
    required this.topPadding,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    return buildBody(context);
  }

  @override
  Widget buildBody(BuildContext context) {
    return NotificationListener<UserScrollNotification>(
      onNotification: logic.onUserScroll,
      child: EHWheelSpeedController(
        controller: state.scrollController,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
          controller: state.scrollController,
          scrollBehavior: UIConfig.scrollBehaviourWithScrollBarWithMouse,
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: topPadding)),
            buildDetail(context),
            buildDivider(),
            buildNewVersionHint(),
            buildActions(context),
            buildTags(),
            buildComments(),
            buildThumbnails(),
            buildLoadingThumbnailIndicator(context),
            SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
          ],
        ),
      ),
    );
  }
}

class _ColorSettingDialog extends StatefulWidget {
  final Color initialColor;
  final Color resetColor;

  const _ColorSettingDialog({Key? key, required this.initialColor, required this.resetColor}) : super(key: key);

  @override
  State<_ColorSettingDialog> createState() => _ColorSettingDialogState();
}

class _ColorSettingDialogState extends State<_ColorSettingDialog> {
  late Color selectedColor;

  @override
  void initState() {
    selectedColor = widget.initialColor;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return Dialog(
      backgroundColor: IOS27Palette.elevatedSurface(context),
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
        side: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ColorPicker(
                color: selectedColor,
                pickersEnabled: const <ColorPickerType, bool>{
                  ColorPickerType.both: true,
                  ColorPickerType.primary: false,
                  ColorPickerType.accent: false,
                  ColorPickerType.bw: false,
                  ColorPickerType.custom: false,
                  ColorPickerType.wheel: true,
                },
                pickerTypeLabels: <ColorPickerType, String>{
                  ColorPickerType.both: 'preset'.tr,
                  ColorPickerType.wheel: 'custom'.tr,
                },
                enableTonalPalette: true,
                showColorCode: true,
                colorCodeHasColor: true,
                colorCodeTextStyle: const TextStyle(fontSize: 18),
                enableOpacity: true,
                width: 36,
                height: 36,
                columnSpacing: 16,
                onColorChanged: (Color color) {
                  selectedColor = color;
                },
              ),
              Divider(
                height: 0.5,
                thickness: 0.5,
                color: IOS27Palette.separator(context).withValues(alpha: 0.35),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    minimumSize: const Size(44, 38),
                    onPressed: backRoute,
                    child: Text(
                      'cancel'.tr,
                      style: TextStyle(fontSize: 15.5, color: IOS27Palette.secondaryLabel(context)),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    minimumSize: const Size(44, 38),
                    onPressed: () {
                      setState(() => selectedColor = widget.resetColor);
                    },
                    child: Text(
                      'reset'.tr,
                      style: TextStyle(fontSize: 15.5, color: IOS27Palette.appleRed(context)),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    minimumSize: const Size(44, 38),
                    onPressed: () {
                      backRoute(result: selectedColor);
                    },
                    child: Text(
                      'OK'.tr,
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: accent),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

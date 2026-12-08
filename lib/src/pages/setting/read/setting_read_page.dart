import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/pages/setting/keyboard_shortcuts/setting_keyboard_shortcuts_page.dart';
import 'package:jhentai/src/pages/setting/read/tap_zone/setting_tap_zone_page.dart';
import 'package:jhentai/src/setting/read_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../routes/routes.dart';
import '../../../service/log.dart';
import '../../../utils/route_util.dart';
import '../../../utils/text_input_formatter.dart';
import '../../../utils/toast_util.dart';
import '../../home_page.dart';

class SettingReadPage extends StatelessWidget {
  final TextEditingController imageRegionWidthRatioController = TextEditingController(text: readSetting.imageRegionWidthRatio.value.toString());
  final TextEditingController portraitImageRegionWidthRatioController = TextEditingController(text: readSetting.portraitImageRegionWidthRatio.value.toString());
  final TextEditingController landscapeImageRegionWidthRatioController =
      TextEditingController(text: readSetting.landscapeImageRegionWidthRatio.value.toString());
  final TextEditingController imageMaxKilobytesController = TextEditingController(text: readSetting.maxImageKilobyte.value.toString());

  SettingReadPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('readSetting'.tr)),
      body: Builder(
        builder: (context) => SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Obx(
                () {
                  final bool showTop2BottomOptions = GetPlatform.isMobile && readSetting.enableOrientationSpecificReadDirection.isTrue
                      ? (readSetting.portraitReadDirection.value == ReadDirection.top2bottomList ||
                          readSetting.landscapeReadDirection.value == ReadDirection.top2bottomList)
                      : readSetting.readDirection.value == ReadDirection.top2bottomList;

                  return ListView(
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                    children: [
                      // Group 1: Display & Immersion
                      IOS27GroupedSection(
                        children: [
                          if (GetPlatform.isMobile || GetPlatform.isWindows) _buildEnableImmersiveMode(),
                          _buildKeepScreenAwake(),
                          if (GetPlatform.isMobile) _buildEnableCustomReadBrightness(),
                          if (GetPlatform.isMobile) _buildCustomReadBrightness(),
                          _buildShowThumbnails(),
                          _buildShowScrollBar(),
                          _buildShowStatusInfo(),
                        ],
                      ),

                      // Group 2: Gestures & Controls
                      IOS27GroupedSection(
                        children: [
                          if (GetPlatform.isMobile) _buildEnablePageTurnByVolumeKeys(),
                          _buildEnablePageTurnAnime(),
                          _buildEnableDoubleTapToScaleUp(),
                          _buildEnableTapDragToScaleUp(),
                          _buildEnableBottomMenu(),
                          _buildEnableAutoSwitchGallery(),
                          _buildTapZoneStyle(context),
                          if (GetPlatform.isDesktop) _buildUseThirdPartyViewer(),
                          if (GetPlatform.isDesktop) _buildThirdPartyViewerPath(),
                          if (GetPlatform.isDesktop) _buildKeyboardShortcuts(context),
                        ],
                      ),

                      // Group 3: Direction & Layout
                      IOS27GroupedSection(
                        children: [
                          if (GetPlatform.isMobile) _buildDeviceDirection(),
                          if (GetPlatform.isMobile) _buildEnableOrientationSpecificReadDirection(),
                          if (GetPlatform.isMobile && readSetting.enableOrientationSpecificReadDirection.isTrue) _buildPortraitReadDirection(),
                          if (GetPlatform.isMobile && readSetting.enableOrientationSpecificReadDirection.isTrue) _buildLandscapeReadDirection(),
                          if (!GetPlatform.isMobile || readSetting.enableOrientationSpecificReadDirection.isFalse) _buildReadDirection(),
                          _buildAutoDetectWebtoon(),
                          if (showTop2BottomOptions) _buildNotchOptimization(),
                          if (GetPlatform.isMobile && readSetting.enableOrientationSpecificReadDirection.isTrue) ...[
                            if (readSetting.portraitReadDirection.value == ReadDirection.top2bottomList)
                              _buildPortraitImageRegionWidthRatio(context),
                            if (readSetting.landscapeReadDirection.value == ReadDirection.top2bottomList)
                              _buildLandscapeImageRegionWidthRatio(context),
                          ],
                          if (!GetPlatform.isMobile || readSetting.enableOrientationSpecificReadDirection.isFalse)
                            if (readSetting.readDirection.value == ReadDirection.top2bottomList) _buildImageRegionWidthRatio(context),
                          if (GetPlatform.isMobile && readSetting.enableOrientationSpecificReadDirection.isTrue) ...[
                            if (readSetting.portraitReadDirection.value == ReadDirection.left2rightDoubleColumn ||
                                readSetting.portraitReadDirection.value == ReadDirection.right2leftDoubleColumn)
                              _buildPortraitDisplayFirstPageAlone(),
                            if (readSetting.landscapeReadDirection.value == ReadDirection.left2rightDoubleColumn ||
                                readSetting.landscapeReadDirection.value == ReadDirection.right2leftDoubleColumn)
                              _buildLandscapeDisplayFirstPageAlone(),
                          ],
                          if (!GetPlatform.isMobile || readSetting.enableOrientationSpecificReadDirection.isFalse)
                            if (readSetting.isInDoubleColumnReadDirection) _buildDisplayFirstPageAlone(),
                          if (readSetting.isInListReadDirection) _buildAutoModeStyle(),
                          if (readSetting.isInListReadDirection) _buildTurnPageMode(),
                          _buildImageSpace(),
                        ],
                      ),

                      // Group 4: Compression & Preloading
                      IOS27GroupedSection(
                        children: [
                          _buildEnableImageMaxKilobytes(),
                          if (readSetting.enableMaxImageKilobyte.isTrue) _buildImageMaxKilobytes(context),
                          if (readSetting.isInListReadDirection) _buildPreloadDistanceInOnlineMode(),
                          if (readSetting.isInListReadDirection) _buildPreloadDistanceInLocalMode(),
                          if (!readSetting.isEveryInListReadDirection) _buildPreloadPageCount(),
                          if (!readSetting.isEveryInListReadDirection) _buildPreloadPageCountInLocalMode(),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEnableImmersiveMode() {
    return IOS27SwitchTile(
      title: 'enableImmersiveMode'.tr,
      subtitle: GetPlatform.isMobile ? 'enableImmersiveHint'.tr : 'enableImmersiveHint4Windows'.tr,
      value: readSetting.enableImmersiveMode.value,
      onChanged: readSetting.saveEnableImmersiveMode,
    );
  }

  Widget _buildKeepScreenAwake() {
    return IOS27SwitchTile(
      title: 'keepScreenAwakeWhenReading'.tr,
      value: readSetting.keepScreenAwakeWhenReading.value,
      onChanged: readSetting.saveKeepScreenAwakeWhenReading,
    );
  }

  Widget _buildEnableCustomReadBrightness() {
    return IOS27SwitchTile(
      title: 'enableCustomReadBrightness'.tr,
      value: readSetting.enableCustomReadBrightness.value,
      onChanged: readSetting.saveEnableCustomReadBrightness,
    );
  }

  Widget _buildShowThumbnails() {
    return IOS27SwitchTile(
      title: 'showThumbnails'.tr,
      value: readSetting.showThumbnails.value,
      onChanged: readSetting.saveShowThumbnails,
    );
  }

  Widget _buildShowScrollBar() {
    return IOS27SwitchTile(
      title: 'showScrollBar'.tr,
      value: readSetting.showScrollBar.value,
      onChanged: readSetting.saveShowScrollBar,
    );
  }

  Widget _buildCustomReadBrightness() {
    return IOS27SliderTile(
      leadingIcon: CupertinoIcons.sun_max_fill,
      valueText: readSetting.customBrightness.value.toString(),
      value: readSetting.customBrightness.value.toDouble(),
      min: 0,
      max: 100,
      onChanged: (double value) => readSetting.saveCustomBrightness(value.toInt()),
    );
  }

  Widget _buildImageSpace() {
    return IOS27PickerTile<int>(
      title: 'spaceBetweenImages'.tr,
      value: readSetting.imageSpace.value,
      onChanged: readSetting.saveImageSpace,
      options: const [
        IOS27PickerOption(value: 0, label: '0'),
        IOS27PickerOption(value: 2, label: '2'),
        IOS27PickerOption(value: 4, label: '4'),
        IOS27PickerOption(value: 6, label: '6'),
        IOS27PickerOption(value: 7, label: '8'),
        IOS27PickerOption(value: 10, label: '10'),
      ],
    );
  }

  Widget _buildShowStatusInfo() {
    return IOS27SwitchTile(
      title: 'showStatusInfo'.tr,
      value: readSetting.showStatusInfo.value,
      onChanged: readSetting.saveShowStatusInfo,
    );
  }

  Widget _buildEnablePageTurnByVolumeKeys() {
    return IOS27SwitchTile(
      title: 'enablePageTurnByVolumeKeys'.tr,
      subtitle: GetPlatform.isIOS ? 'enablePageTurnByVolumeKeysHint'.tr : null,
      value: readSetting.enablePageTurnByVolumeKeys.value,
      onChanged: readSetting.saveEnablePageTurnByVolumeKeys,
    );
  }

  Widget _buildEnablePageTurnAnime() {
    return IOS27SwitchTile(
      title: 'enablePageTurnAnime'.tr,
      value: readSetting.enablePageTurnAnime.value,
      onChanged: readSetting.saveEnablePageTurnAnime,
    );
  }

  Widget _buildEnableDoubleTapToScaleUp() {
    return IOS27SwitchTile(
      title: 'enableDoubleTapToScaleUp'.tr,
      value: readSetting.enableDoubleTapToScaleUp.value,
      onChanged: readSetting.saveEnableDoubleTapToScaleUp,
    );
  }

  Widget _buildEnableTapDragToScaleUp() {
    return IOS27SwitchTile(
      title: 'enableTapDragToScaleUp'.tr,
      value: readSetting.enableTapDragToScaleUp.value,
      onChanged: readSetting.saveEnableTapDragToScaleUp,
    );
  }

  Widget _buildEnableBottomMenu() {
    return IOS27SwitchTile(
      title: 'enableBottomMenu'.tr,
      value: readSetting.enableBottomMenu.value,
      onChanged: readSetting.saveEnableBottomMenu,
    );
  }

  Widget _buildEnableAutoSwitchGallery() {
    return IOS27SwitchTile(
      title: 'enableAutoSwitchGallery'.tr,
      subtitle: 'enableAutoSwitchGalleryHint'.tr,
      value: readSetting.enableAutoSwitchGallery.value,
      onChanged: readSetting.saveEnableAutoSwitchGallery,
    );
  }

  Widget _buildTapZoneStyle(BuildContext context) {
    return IOS27NavigationTile(
      title: 'tapZoneStyle'.tr,
      subtitle: 'tapZoneStyleHint'.tr,
      onTap: () {
        final rootNav = Navigator.of(context, rootNavigator: true);
        final nearestNav = Navigator.of(context);
        if (rootNav != nearestNav &&
            nearestNav.widget.key != Get.keys[left] &&
            nearestNav.widget.key != Get.keys[right] &&
            nearestNav.widget.key != Get.keys[leftV2] &&
            nearestNav.widget.key != Get.keys[rightV2]) {
          nearestNav.push(
            CupertinoPageRoute(builder: (_) => const SettingTapZonePage()),
          );
        } else {
          toRoute(Routes.settingTapZoneStyle);
        }
      },
    );
  }

  Widget _buildEnableImageMaxKilobytes() {
    return IOS27SwitchTile(
      title: 'enableImageMaxKilobytes'.tr,
      value: readSetting.enableMaxImageKilobyte.value,
      onChanged: readSetting.saveEnableMaxImageKilobyte,
    );
  }

  Widget _buildNumericInputTile(
    BuildContext context, {
    required String title,
    required TextEditingController controller,
    required String suffix,
    required List<TextInputFormatter> formatters,
    required VoidCallback onSave,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 15.5, color: IOS27Palette.label(context), letterSpacing: -0.2),
            ),
          ),
          SizedBox(
            width: 64,
            height: 34,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: IOS27Palette.label(context)),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              ),
              inputFormatters: formatters,
              onSubmitted: (_) => onSave(),
            ),
          ),
          const SizedBox(width: 6),
          Text(suffix, style: TextStyle(fontSize: 14, color: IOS27Palette.secondaryLabel(context))),
          const SizedBox(width: 4),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: const Size(30, 30),
            onPressed: onSave,
            child: Icon(CupertinoIcons.checkmark_circle_fill, size: 22, color: UIConfig.resumePauseButtonColor(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildImageMaxKilobytes(BuildContext context) {
    return _buildNumericInputTile(
      context,
      title: 'imageMaxKilobytes'.tr,
      controller: imageMaxKilobytesController,
      suffix: 'KB',
      formatters: [FilteringTextInputFormatter.digitsOnly, IntRangeTextInputFormatter(minValue: 1)],
      onSave: () {
        int? value = int.tryParse(imageMaxKilobytesController.value.text);
        if (value == null) {
          return;
        }
        readSetting.saveMaxImageKilobyte(value);
        toast('saveSuccess'.tr);
      },
    );
  }

  Widget _buildDeviceDirection() {
    return IOS27PickerTile<DeviceDirection>(
      title: 'deviceOrientation'.tr,
      value: readSetting.deviceDirection.value,
      onChanged: readSetting.saveDeviceDirection,
      options: [
        IOS27PickerOption(value: DeviceDirection.followSystem, label: 'followSystem'.tr),
        IOS27PickerOption(value: DeviceDirection.landscape, label: 'landscape'.tr),
        IOS27PickerOption(value: DeviceDirection.portrait, label: 'portrait'.tr),
      ],
    );
  }

  Widget _buildEnableOrientationSpecificReadDirection() {
    return IOS27SwitchTile(
      title: 'enableOrientationSpecificReadDirection'.tr,
      subtitle: 'enableOrientationSpecificReadDirectionHint'.tr,
      value: readSetting.enableOrientationSpecificReadDirection.value,
      onChanged: readSetting.saveEnableOrientationSpecificReadDirection,
    );
  }

  Widget _buildPortraitReadDirection() {
    return IOS27PickerTile<ReadDirection>(
      title: 'portraitReadDirection'.tr,
      value: readSetting.portraitReadDirection.value,
      onChanged: readSetting.savePortraitReadDirection,
      options: ReadDirection.values.map((e) => IOS27PickerOption(value: e, label: e.name.tr)).toList(),
    );
  }

  Widget _buildLandscapeReadDirection() {
    return IOS27PickerTile<ReadDirection>(
      title: 'landscapeReadDirection'.tr,
      value: readSetting.landscapeReadDirection.value,
      onChanged: readSetting.saveLandscapeReadDirection,
      options: ReadDirection.values.map((e) => IOS27PickerOption(value: e, label: e.name.tr)).toList(),
    );
  }

  Widget _buildAutoDetectWebtoon() {
    return IOS27SwitchTile(
      title: 'autoDetectWebtoon'.tr,
      subtitle: 'autoDetectWebtoonHint'.tr,
      value: readSetting.autoDetectWebtoon.value,
      onChanged: readSetting.saveAutoDetectWebtoon,
    );
  }

  Widget _buildReadDirection() {
    return IOS27PickerTile<ReadDirection>(
      title: 'readDirection'.tr,
      value: readSetting.readDirection.value,
      onChanged: readSetting.saveReadDirection,
      options: ReadDirection.values.map((e) => IOS27PickerOption(value: e, label: e.name.tr)).toList(),
    );
  }

  Widget _buildNotchOptimization() {
    return IOS27SwitchTile(
      title: 'notchOptimization'.tr,
      subtitle: 'notchOptimizationHint'.tr,
      value: readSetting.notchOptimization.value,
      onChanged: readSetting.saveNotchOptimization,
    );
  }

  Widget _buildImageRegionWidthRatio(BuildContext context) {
    return _buildNumericInputTile(
      context,
      title: 'imageRegionWidthRatio'.tr,
      controller: imageRegionWidthRatioController,
      suffix: '%',
      formatters: [FilteringTextInputFormatter.digitsOnly, IntRangeTextInputFormatter(minValue: 1, maxValue: 100)],
      onSave: _saveImageRegionWidthRatio,
    );
  }

  void _saveImageRegionWidthRatio() {
    int? value = int.tryParse(imageRegionWidthRatioController.value.text);
    if (value == null) {
      return;
    }
    readSetting.saveImageRegionWidthRatio(value);
    toast('saveSuccess'.tr);
  }

  Widget _buildPortraitImageRegionWidthRatio(BuildContext context) {
    return _buildNumericInputTile(
      context,
      title: 'portraitImageRegionWidthRatio'.tr,
      controller: portraitImageRegionWidthRatioController,
      suffix: '%',
      formatters: [FilteringTextInputFormatter.digitsOnly, IntRangeTextInputFormatter(minValue: 1, maxValue: 100)],
      onSave: _savePortraitImageRegionWidthRatio,
    );
  }

  void _savePortraitImageRegionWidthRatio() {
    int? value = int.tryParse(portraitImageRegionWidthRatioController.value.text);
    if (value == null) {
      return;
    }
    readSetting.savePortraitImageRegionWidthRatio(value);
    toast('saveSuccess'.tr);
  }

  Widget _buildLandscapeImageRegionWidthRatio(BuildContext context) {
    return _buildNumericInputTile(
      context,
      title: 'landscapeImageRegionWidthRatio'.tr,
      controller: landscapeImageRegionWidthRatioController,
      suffix: '%',
      formatters: [FilteringTextInputFormatter.digitsOnly, IntRangeTextInputFormatter(minValue: 1, maxValue: 100)],
      onSave: _saveLandscapeImageRegionWidthRatio,
    );
  }

  void _saveLandscapeImageRegionWidthRatio() {
    int? value = int.tryParse(landscapeImageRegionWidthRatioController.value.text);
    if (value == null) {
      return;
    }
    readSetting.saveLandscapeImageRegionWidthRatio(value);
    toast('saveSuccess'.tr);
  }

  Widget _buildUseThirdPartyViewer() {
    return IOS27SwitchTile(
      title: 'useThirdPartyViewer'.tr,
      value: readSetting.useThirdPartyViewer.value,
      onChanged: readSetting.saveUseThirdPartyViewer,
    );
  }

  Widget _buildThirdPartyViewerPath() {
    return IOS27NavigationTile(
      title: 'thirdPartyViewerPath'.tr,
      subtitle: readSetting.thirdPartyViewerPath.value,
      onTap: () async {
        FilePickerResult? result;
        try {
          result = await FilePicker.platform.pickFiles();
        } on Exception catch (e) {
          log.error('Pick 3-rd party viewer failed', e);
          log.uploadError(e);
        }

        if (result == null || result.files.single.path == null) {
          return;
        }

        readSetting.saveThirdPartyViewerPath(result.files.single.path!);
      },
    );
  }

  Widget _buildKeyboardShortcuts(BuildContext context) {
    return IOS27NavigationTile(
      title: 'keyboardShortcuts'.tr,
      subtitle: 'keyboardShortcutsHint'.tr,
      onTap: () {
        final rootNav = Navigator.of(context, rootNavigator: true);
        final nearestNav = Navigator.of(context);
        if (rootNav != nearestNav &&
            nearestNav.widget.key != Get.keys[left] &&
            nearestNav.widget.key != Get.keys[right] &&
            nearestNav.widget.key != Get.keys[leftV2] &&
            nearestNav.widget.key != Get.keys[rightV2]) {
          nearestNav.push(
            CupertinoPageRoute(builder: (_) => const SettingKeyboardShortcutsPage()),
          );
        } else {
          toRoute(Routes.settingKeyboardShortcuts);
        }
      },
    );
  }

  static const List<IOS27PickerOption<int>> _preloadOptions = [
    IOS27PickerOption(value: 0, label: '0'),
    IOS27PickerOption(value: 1, label: '1'),
    IOS27PickerOption(value: 2, label: '2'),
    IOS27PickerOption(value: 3, label: '3'),
    IOS27PickerOption(value: 5, label: '5'),
    IOS27PickerOption(value: 8, label: '8'),
    IOS27PickerOption(value: 10, label: '10'),
  ];

  Widget _buildPreloadDistanceInOnlineMode() {
    return IOS27PickerTile<int>(
      title: 'preloadDistanceInOnlineMode'.tr,
      value: readSetting.preloadDistance.value,
      valueSuffix: 'ScreenHeight'.tr,
      onChanged: readSetting.savePreloadDistance,
      options: _preloadOptions,
    );
  }

  Widget _buildPreloadDistanceInLocalMode() {
    return IOS27PickerTile<int>(
      title: 'preloadDistanceInLocalMode'.tr,
      value: readSetting.preloadDistanceLocal.value,
      valueSuffix: 'ScreenHeight'.tr,
      onChanged: readSetting.savePreloadDistanceLocal,
      options: _preloadOptions,
    );
  }

  Widget _buildPreloadPageCount() {
    return IOS27PickerTile<int>(
      title: 'preloadPageCount'.tr,
      value: readSetting.preloadPageCount.value,
      onChanged: readSetting.savePreloadPageCount,
      options: _preloadOptions,
    );
  }

  Widget _buildPreloadPageCountInLocalMode() {
    return IOS27PickerTile<int>(
      title: 'preloadPageCountInLocalMode'.tr,
      value: readSetting.preloadPageCountLocal.value,
      onChanged: readSetting.savePreloadPageCountLocal,
      options: _preloadOptions,
    );
  }

  Widget _buildDisplayFirstPageAlone() {
    return IOS27SwitchTile(
      title: 'displayFirstPageAloneGlobally'.tr,
      value: readSetting.displayFirstPageAlone.value,
      onChanged: readSetting.saveDisplayFirstPageAlone,
    );
  }

  Widget _buildPortraitDisplayFirstPageAlone() {
    return IOS27SwitchTile(
      title: 'portraitDisplayFirstPageAlone'.tr,
      value: readSetting.portraitDisplayFirstPageAlone.value,
      onChanged: readSetting.savePortraitDisplayFirstPageAlone,
    );
  }

  Widget _buildLandscapeDisplayFirstPageAlone() {
    return IOS27SwitchTile(
      title: 'landscapeDisplayFirstPageAlone'.tr,
      value: readSetting.landscapeDisplayFirstPageAlone.value,
      onChanged: readSetting.saveLandscapeDisplayFirstPageAlone,
    );
  }

  Widget _buildAutoModeStyle() {
    return IOS27PickerTile<AutoModeStyle>(
      title: 'autoModeStyle'.tr,
      value: readSetting.autoModeStyle.value,
      onChanged: readSetting.saveAutoModeStyle,
      options: [
        IOS27PickerOption(value: AutoModeStyle.scroll, label: 'scroll'.tr),
        IOS27PickerOption(value: AutoModeStyle.turnPage, label: 'turnPage'.tr),
      ],
    );
  }

  Widget _buildTurnPageMode() {
    return IOS27PickerTile<TurnPageMode>(
      title: 'turnPageMode'.tr,
      subtitle: 'turnPageModeHint'.tr,
      value: readSetting.turnPageMode.value,
      onChanged: readSetting.saveTurnPageMode,
      options: [
        IOS27PickerOption(value: TurnPageMode.image, label: 'image'.tr),
        IOS27PickerOption(value: TurnPageMode.screen, label: 'screen'.tr),
        IOS27PickerOption(value: TurnPageMode.adaptive, label: 'adaptive'.tr),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../model/jh_layout.dart';
import '../../../routes/routes.dart';
import '../../../utils/route_util.dart';

class SettingStylePage extends StatelessWidget {
  const SettingStylePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('styleSetting'.tr)),
      body: Builder(
        builder: (context) => SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Obx(
                () => ListView(
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                  children: [
                    IOS27GroupedSection(
                      children: [
                        _buildBrightness(),
                        _buildThemeColor(),
                      ],
                    ),
                    IOS27GroupedSection(
                      children: [
                        _buildListMode(),
                        if (styleSetting.isInWaterFlowListMode) _buildCrossAxisCountInWaterFallFlow(),
                        _buildPageListMode(),
                        _buildCrossAxisCountInGridDownloadPageForGroup(),
                        _buildCrossAxisCountInGridDownloadPageForGallery(),
                        _buildCrossAxisCountInDetailPage(),
                        if (!styleSetting.isInWaterFlowListMode) _buildMoveCover2RightSide(),
                      ],
                    ),
                    IOS27GroupedSection(
                      children: _buildLayoutChildren(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrightness() {
    return IOS27PickerTile<ThemeMode>(
      title: 'themeMode'.tr,
      value: styleSetting.themeMode.value,
      onChanged: styleSetting.saveThemeMode,
      options: [
        IOS27PickerOption(value: ThemeMode.light, label: 'light'.tr),
        IOS27PickerOption(value: ThemeMode.dark, label: 'dark'.tr),
        IOS27PickerOption(value: ThemeMode.system, label: 'followSystem'.tr),
      ],
    );
  }

  Widget _buildThemeColor() {
    return IOS27NavigationTile(
      title: 'themeColor'.tr,
      onTap: () => toRoute(Routes.themeColor),
    );
  }

  Widget _buildListMode() {
    return IOS27PickerTile<ListMode>(
      title: 'listStyle'.tr,
      value: styleSetting.listMode.value,
      onChanged: styleSetting.saveListMode,
      options: [
        IOS27PickerOption(value: ListMode.flat, label: 'flat'.tr),
        IOS27PickerOption(value: ListMode.flatWithoutTags, label: 'flatWithoutTags'.tr),
        IOS27PickerOption(value: ListMode.listWithTags, label: 'listWithTags'.tr),
        IOS27PickerOption(value: ListMode.listWithoutTags, label: 'listWithoutTags'.tr),
        IOS27PickerOption(value: ListMode.waterfallFlowSmall, label: 'waterfallFlowSmall'.tr),
        IOS27PickerOption(value: ListMode.waterfallFlowMedium, label: 'waterfallFlowMedium'.tr),
        IOS27PickerOption(value: ListMode.waterfallFlowBig, label: 'waterfallFlowBig'.tr),
      ],
    );
  }

  List<IOS27PickerOption<int?>> _columnCountOptions() => [
        IOS27PickerOption(value: null, label: 'auto'.tr),
        IOS27PickerOption(value: 2, label: '2'.tr),
        IOS27PickerOption(value: 3, label: '3'.tr),
        IOS27PickerOption(value: 4, label: '4'.tr),
        IOS27PickerOption(value: 5, label: '5'.tr),
        IOS27PickerOption(value: 6, label: '6'.tr),
      ];

  Widget _buildCrossAxisCountInWaterFallFlow() {
    return IOS27PickerTile<int?>(
      title: 'crossAxisCountInWaterFallFlow'.tr,
      value: styleSetting.crossAxisCountInWaterFallFlow.value,
      onChanged: styleSetting.saveCrossAxisCountInWaterFallFlow,
      options: _columnCountOptions(),
    );
  }

  Widget _buildCrossAxisCountInGridDownloadPageForGroup() {
    return IOS27PickerTile<int?>(
      title: 'crossAxisCountInGridDownloadPageForGroup'.tr,
      value: styleSetting.crossAxisCountInGridDownloadPageForGroup.value,
      onChanged: styleSetting.saveCrossAxisCountInGridDownloadPageForGroup,
      options: _columnCountOptions(),
    );
  }

  Widget _buildCrossAxisCountInGridDownloadPageForGallery() {
    return IOS27PickerTile<int?>(
      title: 'crossAxisCountInGridDownloadPageForGallery'.tr,
      value: styleSetting.crossAxisCountInGridDownloadPageForGallery.value,
      onChanged: styleSetting.saveCrossAxisCountInGridDownloadPageForGallery,
      options: _columnCountOptions(),
    );
  }

  Widget _buildCrossAxisCountInDetailPage() {
    return IOS27PickerTile<int?>(
      title: 'crossAxisCountInDetailPage'.tr,
      value: styleSetting.crossAxisCountInDetailPage.value,
      onChanged: styleSetting.saveCrossAxisCountInDetailPage,
      options: _columnCountOptions(),
    );
  }

  Widget _buildPageListMode() {
    return IOS27NavigationTile(
      title: 'pageListStyle'.tr,
      onTap: () => toRoute(Routes.pageListStyle),
    );
  }

  Widget _buildMoveCover2RightSide() {
    return IOS27SwitchTile(
      title: 'moveCover2RightSide'.tr,
      subtitle: 'needRestart'.tr,
      value: styleSetting.moveCover2RightSide.value,
      onChanged: styleSetting.saveMoveCover2RightSide,
    );
  }

  List<Widget> _buildLayoutChildren() {
    return [
      IOS27SwitchTile(
        title: 'layoutFollowOrientation'.tr,
        subtitle: 'layoutFollowOrientationHint'.tr,
        value: styleSetting.layoutFollowOrientation.value,
        onChanged: switchLayoutFollowOrientation,
      ),
      if (styleSetting.layoutFollowOrientation.isFalse)
        IOS27PickerTile<LayoutMode>(
          title: 'layoutMode'.tr,
          subtitle: JHLayout.allLayouts.firstWhere((e) => e.mode == styleSetting.layout.value).desc,
          value: styleSetting.actualLayout,
          onChanged: switchLayoutMode,
          options: JHLayout.allLayouts
              .map((e) => IOS27PickerOption(value: e.mode, label: e.name, enabled: e.isSupported()))
              .toList(),
        ),
      if (styleSetting.layoutFollowOrientation.isTrue)
        IOS27PickerTile<LayoutMode>(
          title: 'portraitLayout'.tr,
          subtitle: JHLayout.allLayouts.firstWhere((e) => e.mode == styleSetting.portraitLayout.value).desc,
          value: styleSetting.portraitLayout.value,
          onChanged: switchPortraitLayoutMode,
          options: JHLayout.allLayouts
              .map((e) => IOS27PickerOption(value: e.mode, label: e.name, enabled: e.isSupportedIn(Orientation.portrait)))
              .toList(),
        ),
      if (styleSetting.layoutFollowOrientation.isTrue)
        IOS27PickerTile<LayoutMode>(
          title: 'landscapeLayout'.tr,
          subtitle: JHLayout.allLayouts.firstWhere((e) => e.mode == styleSetting.landscapeLayout.value).desc,
          value: styleSetting.landscapeLayout.value,
          onChanged: switchLandscapeLayoutMode,
          options: JHLayout.allLayouts
              .map((e) => IOS27PickerOption(value: e.mode, label: e.name, enabled: e.isSupportedIn(Orientation.landscape)))
              .toList(),
        ),
    ];
  }
}

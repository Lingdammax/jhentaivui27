import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/model/tab_bar_icon.dart';
import 'package:jhentai/src/pages/download/download_base_page.dart';
import 'package:jhentai/src/service/tag_search_order_service.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../../consts/locale_consts.dart';
import '../../../l18n/locale_text.dart';
import '../../../model/jh_layout.dart';
import '../../../routes/routes.dart';
import '../../../service/tag_translation_service.dart';
import '../../../setting/preference_setting.dart';
import '../../../setting/style_setting.dart';
import '../../../utils/locale_util.dart';
import '../../../utils/route_util.dart';
import '../../../widget/loading_state_indicator.dart';

class SettingPreferencePage extends StatelessWidget {
  const SettingPreferencePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('preferenceSetting'.tr)),
      body: Builder(
        builder: (context) => Obx(
          () => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 10,
                  bottom: MediaQuery.paddingOf(context).bottom + 48,
                ),
                children: [
                  // Group 1: Language & Tag Translation
                  IOS27GroupedSection(
                    children: [
                      _buildLanguage(),
                      _buildTagTranslate(context),
                      _buildTagOrderOptimization(context),
                      if (preferenceSetting.enableTagZHTranslation.isTrue)
                        _buildShowR18GImageDirectly().fadeIn(const Key('showR18GImageDirectly')),
                    ],
                  ),

                  // Group 2: Navigation & Layout
                  IOS27GroupedSection(
                    children: [
                      _buildDefaultTab(),
                      _buildDefaultDownloadTab(),
                      if (styleSetting.isInV2Layout) _buildSimpleDashboardMode(),
                      if (styleSetting.isInV2Layout) _buildShowBottomNavigation(),
                      if (styleSetting.isInV2Layout || styleSetting.actualLayout == LayoutMode.desktop)
                        _buildHideScroll2TopButton(),
                      if (GetPlatform.isDesktop && styleSetting.isInDesktopLayout) _buildLaunchInFullScreen(),
                    ],
                  ),

                  // Group 3: Gestures
                  IOS27GroupedSection(
                    children: [
                      _buildEnableSwipeBackGesture(),
                      if (styleSetting.isInV2Layout) _buildEnableLeftMenuDrawerGesture(),
                      if (styleSetting.isInV2Layout) _buildQuickSearch(),
                      if (styleSetting.isInV2Layout) _buildDrawerGestureEdgeWidth(context),
                    ],
                  ),

                  // Group 4: Gallery & Display
                  IOS27GroupedSection(
                    children: [
                      _buildPreloadGalleryCover(),
                      _buildShowAllGalleryTitles(),
                      _buildShowGalleryTagVoteStatus(),
                      _buildShowComments(),
                      _buildShowAllComments(),
                      _buildShowUtcTime(),
                      _buildShowDawnInfo(),
                      _buildShowEncounterMonster(),
                    ],
                  ),

                  // Group 5: Defaults & Search
                  IOS27GroupedSection(
                    children: [
                      _buildEnableDefaultFavorite(),
                      _buildEnableDefaultTagSet(),
                      _buildTagSearchConfig(),
                    ],
                  ),

                  // Group 6: Safety & Blocking
                  IOS27GroupedSection(
                    children: [
                      _buildConfirmDestructiveActions(),
                      _buildUseBuiltInBlockedUsers(context),
                      _buildBlockRules(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionSwitchTile(
    BuildContext context, {
    required String title,
    String? subtitle,
    required Widget action,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 34),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w400,
                      color: IOS27Palette.label(context),
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        color: IOS27Palette.secondaryLabel(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            action,
            const SizedBox(width: 6),
            CupertinoSwitch(
              value: value,
              activeTrackColor: IOS27Palette.appleGreen(context),
              onChanged: (v) {
                HapticFeedback.selectionClick();
                onChanged(v);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguage() {
    return IOS27PickerTile<Locale>(
      title: 'language'.tr,
      value: preferenceSetting.locale.value,
      onChanged: preferenceSetting.saveLanguage,
      options: LocaleText()
          .keys
          .keys
          .map(
            (localeCode) => IOS27PickerOption<Locale>(
              value: localeCode2Locale(localeCode),
              label: LocaleConsts.localeCode2Description[localeCode]!,
            ),
          )
          .toList(),
    );
  }

  Widget _buildTagTranslate(BuildContext context) {
    final String? subtitle = tagTranslationService.loadingState.value == LoadingState.success
        ? '${'version'.tr}: ${tagTranslationService.timeStamp.value ?? ''}'
        : tagTranslationService.loadingState.value == LoadingState.loading
            ? '${'downloadTagTranslationHint'.tr}${tagTranslationService.downloadProgress.value}'
            : tagTranslationService.loadingState.value == LoadingState.error
                ? 'downloadFailed'.tr
                : null;

    return _buildActionSwitchTile(
      context,
      title: 'enableTagZHTranslation'.tr,
      subtitle: subtitle,
      action: LoadingStateIndicator(
        useCupertinoIndicator: true,
        loadingState: tagTranslationService.loadingState.value,
        indicatorRadius: 10,
        width: 36,
        idleWidgetBuilder: () => CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(34, 34),
          onPressed: tagTranslationService.fetchDataFromGithub,
          child: Icon(
            CupertinoIcons.refresh,
            size: 19,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        errorWidgetSameWithIdle: true,
        successWidgetSameWithIdle: true,
      ),
      value: preferenceSetting.enableTagZHTranslation.value,
      onChanged: (value) {
        preferenceSetting.saveEnableTagZHTranslation(value);
        if (value == true && tagTranslationService.loadingState.value != LoadingState.success) {
          tagTranslationService.fetchDataFromGithub();
        }
      },
    );
  }

  Widget _buildTagOrderOptimization(BuildContext context) {
    final String subtitle = tagSearchOrderOptimizationService.loadingState.value == LoadingState.success
        ? '${'version'.tr}: ${tagSearchOrderOptimizationService.version.value ?? ''}'
        : tagSearchOrderOptimizationService.loadingState.value == LoadingState.loading
            ? '${'downloadTagTranslationHint'.tr}${tagSearchOrderOptimizationService.downloadProgress.value}'
            : tagSearchOrderOptimizationService.loadingState.value == LoadingState.error
                ? 'downloadFailed'.tr
                : 'zhTagSearchOrderOptimizationHint'.tr;

    return _buildActionSwitchTile(
      context,
      title: 'zhTagSearchOrderOptimization'.tr,
      subtitle: subtitle,
      action: LoadingStateIndicator(
        useCupertinoIndicator: true,
        loadingState: tagSearchOrderOptimizationService.loadingState.value,
        indicatorRadius: 10,
        width: 36,
        idleWidgetBuilder: () => CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(34, 34),
          onPressed: tagSearchOrderOptimizationService.fetchDataFromGithub,
          child: Icon(
            CupertinoIcons.refresh,
            size: 19,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        errorWidgetSameWithIdle: true,
        successWidgetSameWithIdle: true,
      ),
      value: preferenceSetting.enableTagZHSearchOrderOptimization.value,
      onChanged: (value) {
        preferenceSetting.saveEnableTagZHSearchOrderOptimization(value);
        if (value == true && tagSearchOrderOptimizationService.loadingState.value != LoadingState.success) {
          tagSearchOrderOptimizationService.fetchDataFromGithub();
        }
      },
    );
  }

  Widget _buildDefaultTab() {
    return IOS27PickerTile<TabBarIconNameEnum>(
      title: 'defaultTab'.tr,
      value: preferenceSetting.defaultTab.value,
      onChanged: preferenceSetting.saveDefaultTab,
      options: [
        IOS27PickerOption(value: TabBarIconNameEnum.home, label: TabBarIconNameEnum.home.name.tr),
        IOS27PickerOption(value: TabBarIconNameEnum.popular, label: TabBarIconNameEnum.popular.name.tr),
        IOS27PickerOption(value: TabBarIconNameEnum.ranklist, label: TabBarIconNameEnum.ranklist.name.tr),
        IOS27PickerOption(value: TabBarIconNameEnum.favorite, label: TabBarIconNameEnum.favorite.name.tr),
        IOS27PickerOption(value: TabBarIconNameEnum.watched, label: TabBarIconNameEnum.watched.name.tr),
      ],
    );
  }

  Widget _buildDefaultDownloadTab() {
    return IOS27PickerTile<DownloadPageGalleryType>(
      title: 'defaultDownloadTab'.tr,
      value: preferenceSetting.defaultDownloadTab.value,
      onChanged: preferenceSetting.saveDefaultDownloadTab,
      options: [
        IOS27PickerOption(value: DownloadPageGalleryType.download, label: 'download'.tr),
        IOS27PickerOption(value: DownloadPageGalleryType.archive, label: 'archive'.tr),
        IOS27PickerOption(value: DownloadPageGalleryType.local, label: 'local'.tr),
      ],
    );
  }

  Widget _buildSimpleDashboardMode() {
    return IOS27SwitchTile(
      title: 'simpleDashboardMode'.tr,
      subtitle: 'simpleDashboardModeHint'.tr,
      value: preferenceSetting.simpleDashboardMode.value,
      onChanged: preferenceSetting.saveSimpleDashboardMode,
    );
  }

  Widget _buildShowBottomNavigation() {
    return IOS27SwitchTile(
      title: 'hideBottomBar'.tr,
      value: preferenceSetting.hideBottomBar.value,
      onChanged: preferenceSetting.saveHideBottomBar,
    );
  }

  Widget _buildHideScroll2TopButton() {
    return IOS27PickerTile<Scroll2TopButtonModeEnum>(
      title: 'hideScroll2TopButton'.tr,
      value: preferenceSetting.hideScroll2TopButton.value,
      onChanged: preferenceSetting.saveHideScroll2TopButton,
      options: [
        IOS27PickerOption(value: Scroll2TopButtonModeEnum.scrollUp, label: 'whenScrollUp'.tr),
        IOS27PickerOption(value: Scroll2TopButtonModeEnum.scrollDown, label: 'whenScrollDown'.tr),
        IOS27PickerOption(value: Scroll2TopButtonModeEnum.never, label: 'never'.tr),
        IOS27PickerOption(value: Scroll2TopButtonModeEnum.always, label: 'always'.tr),
      ],
    );
  }

  Widget _buildPreloadGalleryCover() {
    return IOS27SwitchTile(
      title: 'preloadGalleryCover'.tr,
      subtitle: 'preloadGalleryCoverHint'.tr,
      value: preferenceSetting.preloadGalleryCover.value,
      onChanged: preferenceSetting.savePreloadGalleryCover,
    );
  }

  Widget _buildEnableSwipeBackGesture() {
    return IOS27SwitchTile(
      title: 'enableSwipeBackGesture'.tr,
      subtitle: 'needRestart'.tr,
      value: preferenceSetting.enableSwipeBackGesture.value,
      onChanged: preferenceSetting.saveEnableSwipeBackGesture,
    );
  }

  Widget _buildEnableLeftMenuDrawerGesture() {
    return IOS27SwitchTile(
      title: 'enableLeftMenuDrawerGesture'.tr,
      value: preferenceSetting.enableLeftMenuDrawerGesture.value,
      onChanged: preferenceSetting.saveEnableLeftMenuDrawerGesture,
    );
  }

  Widget _buildQuickSearch() {
    return IOS27SwitchTile(
      title: 'enableQuickSearchDrawerGesture'.tr,
      value: preferenceSetting.enableQuickSearchDrawerGesture.value,
      onChanged: preferenceSetting.saveEnableQuickSearchDrawerGesture,
    );
  }

  Widget _buildDrawerGestureEdgeWidth(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 11, 16, 0),
          child: Text(
            'drawerGestureEdgeWidth'.tr,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w400,
              color: IOS27Palette.label(context),
              letterSpacing: -0.2,
            ),
          ),
        ),
        Obx(
          () => IOS27SliderTile(
            leadingIcon: CupertinoIcons.arrow_left_right,
            valueText: preferenceSetting.drawerGestureEdgeWidth.value.toString(),
            value: preferenceSetting.drawerGestureEdgeWidth.value.toDouble(),
            min: 20,
            max: 300,
            onChanged: (value) {
              preferenceSetting.drawerGestureEdgeWidth.value = value.toInt();
            },
            onChangeEnd: (value) {
              preferenceSetting.saveDrawerGestureEdgeWidth(value.toInt());
            },
          ),
        ),
      ],
    );
  }

  Widget _buildShowAllGalleryTitles() {
    return IOS27SwitchTile(
      title: 'showAllGalleryTitles'.tr,
      subtitle: 'showAllGalleryTitlesHint'.tr,
      value: preferenceSetting.showAllGalleryTitles.value,
      onChanged: preferenceSetting.saveShowAllGalleryTitles,
    );
  }

  Widget _buildShowGalleryTagVoteStatus() {
    return IOS27SwitchTile(
      title: 'showGalleryTagVoteStatus'.tr,
      subtitle: 'showGalleryTagVoteStatusHint'.tr,
      value: preferenceSetting.showGalleryTagVoteStatus.value,
      onChanged: preferenceSetting.saveShowGalleryTagVoteStatus,
    );
  }

  Widget _buildShowComments() {
    return IOS27SwitchTile(
      title: 'showComments'.tr,
      subtitle: 'showCommentsHint'.tr,
      value: preferenceSetting.showComments.value,
      onChanged: preferenceSetting.saveShowComments,
    );
  }

  Widget _buildShowAllComments() {
    return IOS27SwitchTile(
      title: 'showAllComments'.tr,
      subtitle: 'showAllCommentsHint'.tr,
      value: preferenceSetting.showAllComments.value,
      onChanged: preferenceSetting.saveShowAllComments,
    );
  }

  Widget _buildShowR18GImageDirectly() {
    return IOS27SwitchTile(
      title: 'showR18GImageDirectly'.tr,
      value: preferenceSetting.showR18GImageDirectly.value,
      onChanged: preferenceSetting.saveShowR18GImageDirectly,
    );
  }

  Widget _buildEnableDefaultFavorite() {
    return IOS27SwitchTile(
      title: 'enableDefaultFavorite'.tr,
      subtitle: preferenceSetting.enableDefaultFavorite.isTrue ? 'enableDefaultFavoriteHint'.tr : 'disableDefaultFavoriteHint'.tr,
      value: preferenceSetting.enableDefaultFavorite.value,
      onChanged: preferenceSetting.saveEnableDefaultFavorite,
    );
  }

  Widget _buildEnableDefaultTagSet() {
    return IOS27SwitchTile(
      title: 'enableDefaultTagSet'.tr,
      subtitle: preferenceSetting.enableDefaultTagSet.isTrue ? 'enableDefaultTagSetHint'.tr : 'disableDefaultTagSetHint'.tr,
      value: preferenceSetting.enableDefaultTagSet.value,
      onChanged: preferenceSetting.saveEnableDefaultTagSet,
    );
  }

  Widget _buildLaunchInFullScreen() {
    return IOS27SwitchTile(
      title: 'launchInFullScreen'.tr,
      subtitle: 'launchInFullScreenHint'.tr,
      value: preferenceSetting.launchInFullScreen.value,
      onChanged: preferenceSetting.saveLaunchInFullScreen,
    );
  }

  Widget _buildTagSearchConfig() {
    return IOS27PickerTile<SearchBehaviour>(
      title: 'searchBehaviour'.tr,
      subtitle: preferenceSetting.searchBehaviour.value == SearchBehaviour.inheritAll
          ? 'inheritAllHint'.tr
          : preferenceSetting.searchBehaviour.value == SearchBehaviour.inheritPartially
              ? 'inheritPartiallyHint'.tr
              : 'noneHint'.tr,
      value: preferenceSetting.searchBehaviour.value,
      onChanged: preferenceSetting.saveTagSearchConfig,
      options: [
        IOS27PickerOption(value: SearchBehaviour.inheritAll, label: 'inheritAll'.tr),
        IOS27PickerOption(value: SearchBehaviour.inheritPartially, label: 'inheritPartially'.tr),
        IOS27PickerOption(value: SearchBehaviour.none, label: 'none'.tr),
      ],
    );
  }

  Widget _buildShowUtcTime() {
    return IOS27SwitchTile(
      title: 'showUtcTime'.tr,
      value: preferenceSetting.showUtcTime.value,
      onChanged: preferenceSetting.saveShowUtcTime,
    );
  }

  Widget _buildBlockRules() {
    return IOS27NavigationTile(
      title: 'blockingRules'.tr,
      subtitle: 'blockingRulesHint'.tr,
      onTap: () => toRoute(Routes.blockingRules),
    );
  }

  Widget _buildShowDawnInfo() {
    return IOS27SwitchTile(
      title: 'showDawnInfo'.tr,
      value: preferenceSetting.showDawnInfo.value,
      onChanged: preferenceSetting.saveShowDawnInfo,
    );
  }

  Widget _buildShowEncounterMonster() {
    return IOS27SwitchTile(
      title: 'showEncounterMonster'.tr,
      value: preferenceSetting.showHVInfo.value,
      onChanged: preferenceSetting.saveShowHVInfo,
    );
  }

  Widget _buildUseBuiltInBlockedUsers(BuildContext context) {
    return _buildActionSwitchTile(
      context,
      title: 'useBuiltInBlockedUsers'.tr,
      subtitle: 'useBuiltInBlockedUsersHint'.tr,
      action: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(34, 34),
        onPressed: () => launchUrlString(
          'https://raw.githubusercontent.com/jiangtian616/JHenTai/refs/heads/master/built_in_blocked_user.json',
          mode: LaunchMode.externalApplication,
        ),
        child: Icon(
          CupertinoIcons.question_circle,
          size: 20,
          color: IOS27Palette.secondaryLabel(context),
        ),
      ),
      value: preferenceSetting.useBuiltInBlockedUsers.value,
      onChanged: preferenceSetting.saveUseBuiltInBlockedUsers,
    );
  }

  Widget _buildConfirmDestructiveActions() {
    return IOS27SwitchTile(
      title: 'confirmDestructiveActions'.tr,
      subtitle: 'confirmDestructiveActionsHint'.tr,
      value: preferenceSetting.confirmDestructiveActions.value,
      onChanged: preferenceSetting.saveConfirmDestructiveActions,
    );
  }
}

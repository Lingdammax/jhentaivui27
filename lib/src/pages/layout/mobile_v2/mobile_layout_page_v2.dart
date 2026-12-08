import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:collection/collection.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/model/tab_bar_icon.dart';
import 'package:jhentai/src/pages/download/download_base_page.dart';
import 'package:jhentai/src/pages/layout/mobile_v2/mobile_layout_page_v2_logic.dart';
import 'package:jhentai/src/pages/layout/mobile_v2/mobile_layout_page_v2_state.dart';
import 'package:jhentai/src/pages/layout/mobile_v2/notification/tap_menu_button_notification.dart';
import 'package:jhentai/src/pages/search/quick_search/quick_search_page.dart';
import 'package:jhentai/src/pages/setting/setting_page.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/service/quick_search_service.dart';
import 'package:jhentai/src/setting/user_setting.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/widget/horizontal_safe_area.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/will_pop_interceptor.dart';

import '../../../network/eh_request.dart';
import '../../../setting/preference_setting.dart';
import '../../../widget/eh_alert_dialog.dart';
import 'notification/tap_tab_bat_button_notification.dart';

class MobileLayoutPageV2 extends StatefulWidget {
  const MobileLayoutPageV2({Key? key}) : super(key: key);

  @override
  State<MobileLayoutPageV2> createState() => _MobileLayoutPageV2State();
}

class _MobileLayoutPageV2State extends State<MobileLayoutPageV2> {
  final MobileLayoutPageV2Logic logic = Get.put(MobileLayoutPageV2Logic(), permanent: true);
  final MobileLayoutPageV2State state = Get.find<MobileLayoutPageV2Logic>().state;

  bool _isLeftDrawerOpen = false;
  bool _isRightDrawerOpen = false;

  bool get _isAnyDrawerOpen => _isLeftDrawerOpen || _isRightDrawerOpen;

  @override
  void dispose() {
    MobileLayoutPageV2Logic.leftDrawerOpenNotifier.value = false;
    MobileLayoutPageV2Logic.rightDrawerOpenNotifier.value = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

    return Obx(
      () => WillPopInterceptor(
        child: Scaffold(
          key: MobileLayoutPageV2State.scaffoldKey,
          backgroundColor: IOS27Palette.groupedBackground(context),
          extendBody: true,
          drawerScrimColor: Colors.black.withValues(alpha: isDark ? 0.26 : 0.16),
          drawerEdgeDragWidth: preferenceSetting.drawerGestureEdgeWidth.value.toDouble(),
          drawer: buildLeftDrawer(context),
          drawerEnableOpenDragGesture: preferenceSetting.enableLeftMenuDrawerGesture.isTrue,
          onDrawerChanged: (isOpened) {
            if (_isLeftDrawerOpen != isOpened) {
              setState(() => _isLeftDrawerOpen = isOpened);
            }
            MobileLayoutPageV2Logic.leftDrawerOpenNotifier.value = isOpened;
          },
          endDrawer: buildRightDrawer(context),
          endDrawerEnableOpenDragGesture: preferenceSetting.enableQuickSearchDrawerGesture.isTrue,
          onEndDrawerChanged: (isOpened) {
            if (_isRightDrawerOpen != isOpened) {
              setState(() => _isRightDrawerOpen = isOpened);
            }
            MobileLayoutPageV2Logic.rightDrawerOpenNotifier.value = isOpened;
          },

          /// tab pages are not routes, so they are not wrapped by [EHPage]. Drawers and bottom bar avoid insets by themselves.
          body: HorizontalSafeArea(child: buildBody()),
          bottomNavigationBar: preferenceSetting.hideBottomBar.isTrue
              ? null
              : AnimatedOpacity(
                  opacity: _isAnyDrawerOpen ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  child: IgnorePointer(
                    ignoring: _isAnyDrawerOpen,
                    child: buildBottomNavigationBar(context),
                  ),
                ),
        ),
      ),
    );
  }

  /// Floating rounded iOS 27 Liquid Glass Sidebar Drawer
  Widget buildLeftDrawer(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return Drawer(
      width: 288,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 6, 12),
          child: LiquidGlassContainer(
            borderRadius: IOS27Palette.drawerRadius,
            blurSigma: 28,
            refraction: 14,
            chromatic: 1.5,
            tintOpacity: isDark ? 0.46 : 0.62,
            child: GetBuilder<MobileLayoutPageV2Logic>(
              id: logic.tabBarId,
              builder: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EHUserAvatar(),
                  Divider(
                    height: 0.5,
                    thickness: 0.5,
                    indent: 16,
                    endIndent: 16,
                    color: IOS27Palette.separator(context).withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ScrollConfiguration(
                      behavior: UIConfig.leftDrawerPhysicsBehaviour,
                      child: ListView.builder(
                        key: const PageStorageKey('leftDrawer'),
                        controller: state.scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        itemCount: state.icons.length,
                        scrollCacheExtent: ScrollCacheExtent.pixels(1000),
                        itemBuilder: (context, index) {
                          final TabBarIcon icon = state.icons[index];
                          final bool selected = preferenceSetting.hideBottomBar.isFalse
                              ? (state.selectedNavigationIndex == 1
                                  ? icon.name == TabBarIconNameEnum.download
                                  : state.selectedNavigationIndex == 2
                                      ? icon.name == TabBarIconNameEnum.setting
                                      : state.selectedDrawerTabIndex == index)
                              : state.selectedDrawerTabIndex == index;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  logic.handleTapTabBarButton(index);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    color: selected
                                        ? accent.withValues(alpha: isDark ? 0.86 : 0.90)
                                        : Colors.transparent,
                                    border: selected
                                        ? Border.all(
                                            color: Colors.white.withValues(alpha: isDark ? 0.24 : 0.30),
                                            width: 0.6,
                                          )
                                        : null,
                                    boxShadow: selected
                                        ? [
                                            BoxShadow(
                                              color: accent.withValues(alpha: isDark ? 0.30 : 0.22),
                                              blurRadius: 12,
                                              offset: const Offset(0, 3),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      IconTheme.merge(
                                        data: IconThemeData(
                                          color: selected ? Colors.white : IOS27Palette.secondaryLabel(context),
                                        ),
                                        child: selected ? icon.selectedIcon : icon.unselectedIcon,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          icon.name.name.tr,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                            letterSpacing: -0.2,
                                            color: selected ? Colors.white : IOS27Palette.label(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildRightDrawer(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    return Drawer(
      width: 292,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 12, 10, 12),
          child: LiquidGlassContainer(
            borderRadius: IOS27Palette.drawerRadius,
            blurSigma: 28,
            refraction: 14,
            chromatic: 1.5,
            tintOpacity: isDark ? 0.46 : 0.62,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(IOS27Palette.drawerRadius),
              child: QuickSearchPage(scrollController: quickSearchService.drawerScrollController),
            ),
          ),
        ),
      ),
    );
  }

  /// Authentic iOS 27 Floating Liquid Glass Pill TabBar
  Widget buildBottomNavigationBar(BuildContext context) {
    return GetBuilder<MobileLayoutPageV2Logic>(
      id: logic.bottomNavigationBarId,
      builder: (_) => LiquidGlassFloatingTabBar(
        selectedIndex: state.selectedNavigationIndex,
        onTap: logic.handleTapNavigationBarButton,
        items: [
          LiquidGlassTabItem(
            icon: CupertinoIcons.house,
            activeIcon: CupertinoIcons.house_fill,
            label: 'home'.tr,
          ),
          LiquidGlassTabItem(
            icon: CupertinoIcons.arrow_down_circle,
            activeIcon: CupertinoIcons.arrow_down_circle_fill,
            label: 'download'.tr,
          ),
          LiquidGlassTabItem(
            icon: CupertinoIcons.gear,
            activeIcon: CupertinoIcons.gear_solid,
            label: 'setting'.tr,
          ),
        ],
      ),
    );
  }

  Widget buildBody() {
    return NotificationListener<TapTabBarButtonNotification>(
      child: NotificationListener<TapMenuButtonNotification>(
        child: GetBuilder<MobileLayoutPageV2Logic>(
          id: logic.bodyId,
          builder: (_) => Stack(
            children: [
              Offstage(offstage: state.selectedNavigationIndex != 0, child: buildHomeBody()),
              Offstage(offstage: state.selectedNavigationIndex != 1, child: const DownloadPage()),
              Offstage(offstage: state.selectedNavigationIndex != 2, child: const SettingPage()),
            ],
          ),
        ),
        onNotification: (_) {
          MobileLayoutPageV2State.scaffoldKey.currentState?.openDrawer();
          return true;
        },
      ),
      onNotification: (notification) {
        logic.handleTapTabBarButtonByRouteName(notification.routeName);
        return true;
      },
    );
  }

  /// use [shouldRender] to implement lazy load with [Offstage]
  Widget buildHomeBody() {
    return Stack(
      children: state.icons
          .where((icon) => icon.shouldRender)
          .mapIndexed(
            (index, icon) => Offstage(
              offstage: state.selectedDrawerTabOrder != index,
              child: icon.page.call(),
            ),
          )
          .toList(),
    );
  }
}

class EHUserAvatar extends StatelessWidget {
  const EHUserAvatar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Obx(
        () => MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              HapticFeedback.selectionClick();
              if (!userSetting.hasLoggedIn()) {
                toRoute(Routes.login);
                return;
              }
              bool? result = await Get.dialog(EHDialog(title: '${'logout'.tr} ?'));
              if (result == true) {
                await ehRequest.requestLogout();
              }
            },
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: IOS27Palette.fill(context),
                  foregroundImage: userSetting.avatarImgUrl.value != null
                      ? ExtendedNetworkImageProvider(userSetting.avatarImgUrl.value!, cache: true)
                      : null,
                  child: Icon(
                    userSetting.hasLoggedIn() ? CupertinoIcons.person_crop_circle_fill : CupertinoIcons.person_crop_circle,
                    color: IOS27Palette.secondaryLabel(context),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        userSetting.nickName.value ?? userSetting.userName.value ?? 'tap2Login'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          color: IOS27Palette.label(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        userSetting.hasLoggedIn() ? 'E-Hentai / ExHentai' : 'account'.tr,
                        style: TextStyle(
                          fontSize: 12,
                          color: IOS27Palette.secondaryLabel(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: IOS27Palette.tertiaryLabel(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

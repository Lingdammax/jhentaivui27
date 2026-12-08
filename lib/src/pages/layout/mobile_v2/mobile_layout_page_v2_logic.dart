import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/get_logic_extension.dart';
import 'package:jhentai/src/extension/list_extension.dart';
import 'package:jhentai/src/model/tab_bar_icon.dart';
import 'package:jhentai/src/pages/layout/mobile_v2/mobile_layout_page_v2_state.dart';
import 'package:jhentai/src/utils/route_util.dart';

import '../../../mixin/double_tap_to_refresh_logic_mixin.dart';
import '../../../setting/preference_setting.dart';

class MobileLayoutPageV2Logic extends GetxController with DoubleTapToRefreshLogicMixin {
  static final ValueNotifier<bool> leftDrawerOpenNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> rightDrawerOpenNotifier = ValueNotifier<bool>(false);

  final String bodyId = 'bodyId';
  final String tabBarId = 'tabBarId';
  final String bottomNavigationBarId = 'bottomNavigationBarId';

  @override
  final MobileLayoutPageV2State state = MobileLayoutPageV2State();

  Worker? hideBottomBarLister;
  Worker? simpleModeLister;

  @override
  void onReady() {
    super.onReady();

    /// If user hideBottomBar, reset the selected navigation index to 0
    hideBottomBarLister = ever(preferenceSetting.hideBottomBar, (_) {
      if (preferenceSetting.hideBottomBar.isTrue) {
        handleTapNavigationBarButton(0);
      }
    });

    simpleModeLister = ever(preferenceSetting.simpleDashboardMode, (_) {
      update([bodyId]);
    });
  }

  @override
  void onClose() {
    super.onClose();
    hideBottomBarLister?.dispose();
    simpleModeLister?.dispose();
    state.scrollController.dispose();
    leftDrawerOpenNotifier.value = false;
    rightDrawerOpenNotifier.value = false;
  }

  void handleTapTabBarButton(int index) {
    final TabBarIconNameEnum iconName = state.icons[index].name;
    if (preferenceSetting.hideBottomBar.isFalse) {
      if (iconName == TabBarIconNameEnum.download) {
        MobileLayoutPageV2State.scaffoldKey.currentState?.closeDrawer();
        handleTapNavigationBarButton(1);
        return;
      }
      if (iconName == TabBarIconNameEnum.setting) {
        MobileLayoutPageV2State.scaffoldKey.currentState?.closeDrawer();
        handleTapNavigationBarButton(2);
        return;
      }
    }

    if (state.icons[index].enterNewRoute) {
      MobileLayoutPageV2State.scaffoldKey.currentState?.closeDrawer();
      toRoute(state.icons[index].routeName);
      return;
    }

    // make sure we are at the home tab
    final bool switchedFromOtherNavTab = state.selectedNavigationIndex != 0;
    if (switchedFromOtherNavTab) {
      state.selectedNavigationIndex = 0;
      updateSafely([bodyId, bottomNavigationBarId]);
    }

    state.icons[index].shouldRender = true;

    int prevIndex = state.selectedDrawerTabIndex;
    state.selectedDrawerTabIndex = index;

    MobileLayoutPageV2State.scaffoldKey.currentState?.closeDrawer();
    if (prevIndex != index) {
      update([bodyId, tabBarId]);
    } else if (switchedFromOtherNavTab) {
      update([tabBarId]);
    }
  }

  void handleTapTabBarButtonByRouteName(String routeName) {
    int? index = state.icons.firstIndexWhereOrNull((icon) => icon.routeName == routeName);
    if (index == null) {
      return;
    }

    handleTapTabBarButton(index);
  }

  void handleTapNavigationBarButton(int index) {
    if (index != state.selectedNavigationIndex) {
      state.selectedNavigationIndex = index;
      updateSafely([bodyId, bottomNavigationBarId, tabBarId]);
      return;
    }

    if (index == 0) {
      ScrollController? scrollController = state.icons[state.selectedDrawerTabIndex].scrollController?.call();
      handleTap2Scroll2Top(scrollController);
    }
  }
}

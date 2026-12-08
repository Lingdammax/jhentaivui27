import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/list_extension.dart';
import 'package:jhentai/src/pages/download/download_base_page.dart';
import 'package:jhentai/src/pages/gallery/simple/gallery_page_logic.dart';
import 'package:jhentai/src/pages/history/history_page.dart';
import 'package:jhentai/src/pages/gallery/simple/gallery_page.dart';
import 'package:jhentai/src/pages/popular/popular_page.dart';
import 'package:jhentai/src/pages/setting/setting_page.dart';
import 'package:jhentai/src/pages/watched/watched_page.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/setting/preference_setting.dart';

import '../../../mixin/double_tap_to_refresh_state_mixin.dart';
import '../../../model/tab_bar_icon.dart';
import '../../favorite/favorite_page.dart';
import '../../favorite/favorite_page_logic.dart';
import '../../history/history_page_logic.dart';
import '../../popular/popular_page_logic.dart';
import '../../ranklist/ranklist_page.dart';
import '../../ranklist/ranklist_page_logic.dart';
import '../../search/desktop/desktop_search_page.dart';
import '../../search/desktop/desktop_search_page_logic.dart';
import '../../watched/watched_page_logic.dart';

class DesktopLayoutPageState with DoubleTapToRefreshStateMixin {
  late final List<TabBarIcon> icons;

  int selectedTabIndex = 0;

  /// selectedTabIndex in [shouldRender] icons
  int get selectedTabOrder => icons.where((icon) => icon.shouldRender).toList().indexWhere((icon) => icon.name == icons[selectedTabIndex].name);
  int? hoveringTabIndex;

  final ScrollController leftTabBarScrollController = ScrollController();

  DesktopLayoutPageState() {
    icons = [
      TabBarIcon(
        name: TabBarIconNameEnum.home,
        routeName: Routes.gallery,
        selectedIcon: const Icon(CupertinoIcons.house_fill, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.house, size: 21),
        page: () => GalleryPage(showTitle: true, name: 'home'.tr),
        scrollController: () => Get.find<GalleryPageLogic>().state.scrollController,
        shouldRender: false,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.search,
        routeName: Routes.desktopSearch,
        selectedIcon: const Icon(CupertinoIcons.search, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.search, size: 21),
        page: () => const DesktopSearchPage(),
        scrollController: () =>
            Get.find<DesktopSearchPageLogic>().state.tabLogics[Get.find<DesktopSearchPageLogic>().state.currentTabIndex].state.scrollController,
        shouldRender: true,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.popular,
        routeName: Routes.popular,
        selectedIcon: const Icon(CupertinoIcons.flame_fill, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.flame, size: 21),
        page: () => PopularPage(showTitle: true, name: 'popular'.tr),
        scrollController: () => Get.find<PopularPageLogic>().state.scrollController,
        shouldRender: false,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.ranklist,
        routeName: Routes.ranklist,
        selectedIcon: const Icon(CupertinoIcons.chart_bar_fill, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.chart_bar, size: 21),
        page: () => RanklistPage(showTitle: true, name: 'ranklist'.tr),
        scrollController: () => Get.find<RanklistPageLogic>().state.scrollController,
        shouldRender: false,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.favorite,
        routeName: Routes.favorite,
        selectedIcon: const Icon(CupertinoIcons.heart_fill, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.heart, size: 21),
        page: () => FavoritePage(showTitle: true, name: 'favorite'.tr),
        scrollController: () => Get.find<FavoritePageLogic>().state.scrollController,
        shouldRender: false,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.watched,
        routeName: Routes.watched,
        selectedIcon: const Icon(CupertinoIcons.eye_fill, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.eye, size: 21),
        page: () => WatchedPage(showTitle: true, name: 'watched'.tr),
        scrollController: () => Get.find<WatchedPageLogic>().state.scrollController,
        shouldRender: false,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.history,
        routeName: Routes.history,
        selectedIcon: const Icon(CupertinoIcons.clock_fill, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.clock, size: 21),
        page: () => HistoryPage(showTitle: true, name: 'history'.tr),
        scrollController: () => Get.find<HistoryPageLogic>().state.scrollController,
        shouldRender: false,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.download,
        routeName: Routes.download,
        selectedIcon: const Icon(CupertinoIcons.arrow_down_circle_fill, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.arrow_down_circle, size: 21),
        page: () => const DownloadPage(),
        shouldRender: false,
      ),
      TabBarIcon(
        name: TabBarIconNameEnum.setting,
        routeName: Routes.setting,
        selectedIcon: const Icon(CupertinoIcons.gear_solid, size: 21),
        unselectedIcon: const Icon(CupertinoIcons.gear, size: 21),
        page: () => const SettingPage(),
        shouldRender: true,
      ),
    ];

    selectedTabIndex = icons.firstIndexWhereOrNull((icon) => icon.name == preferenceSetting.defaultTab.value) ?? 0;
    icons[selectedTabIndex].shouldRender = true;
  }
}

import 'package:flutter/rendering.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/pages/base/base_page.dart';
import 'package:jhentai/src/pages/gallery/dashboard/dashboard_page_state.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/eh_dashboard_card.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';

import '../../../config/ui_config.dart';
import '../../layout/mobile_v2/mobile_layout_page_v2_state.dart';
import '../../layout/mobile_v2/notification/tap_tab_bat_button_notification.dart';
import 'dashboard_page_logic.dart';

/// For mobile v2 layout
class DashboardPage extends BasePage {
  const DashboardPage({Key? key})
      : super(
          key: key,
          showMenuButton: true,
          showTitle: true,
          showScroll2TopButton: true,
        );

  @override
  String get name => 'home'.tr;

  @override
  DashboardPageLogic get logic => Get.put<DashboardPageLogic>(DashboardPageLogic(), permanent: true);

  @override
  DashboardPageState get state => Get.find<DashboardPageLogic>().state;

  @override
  List<Widget> buildAppBarActions() {
    return [
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.search, size: 18),
          onPressed: () => toRoute(Routes.mobileV2Search),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(right: 4),
        child: LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.ellipsis, size: 18),
          onPressed: () => MobileLayoutPageV2State.scaffoldKey.currentState?.openEndDrawer(),
        ),
      ),
    ];
  }

  @override
  Widget buildBody(BuildContext context) {
    return GetBuilder<DashboardPageLogic>(
      id: logic.bodyId,
      builder: (_) => Builder(
        builder: (listContext) => NotificationListener<UserScrollNotification>(
          onNotification: logic.onUserScroll,
          child: EHWheelSpeedController(
            controller: state.scrollController,
            child: CustomScrollView(
              key: state.pageStorageKey,
              controller: state.scrollController,
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              scrollBehavior: UIConfig.scrollBehaviourWithScrollBarWithMouse,
              slivers: [
                SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(listContext).top)),
                buildPullDownIndicator(),
                _buildRanklistDesc(),
                _buildRanklist(),
                _buildPopularListDesc(),
                _buildPopular(),
                _buildGalleryDesc(listContext),
                _buildGalleryBody(listContext),
                super.buildLoadMoreIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildPullDownIndicator() {
    return CupertinoSliverRefreshControl(
      refreshTriggerPullDistance: UIConfig.refreshTriggerPullDistance,
      onRefresh: logic.handleRefreshTotalPage,
    );
  }

  Widget _buildRanklistDesc() {
    return const SliverPadding(
      padding: EdgeInsets.only(left: 10, right: 10, top: 4),
      sliver: SliverToBoxAdapter(
        child: _RankListDesc(),
      ),
    );
  }

  Widget _buildRanklist() {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: UIConfig.dashboardCardSize,
        child: GetBuilder<DashboardPageLogic>(
          id: logic.ranklistId,
          builder: (_) => LoadingStateIndicator(
            loadingState: state.ranklistLoadingState,
            errorTapCallback: logic.loadRanklist,
            successWidgetBuilder: () => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: state.ranklistGalleries.length,
              itemBuilder: (_, index) => EHDashboardCard(gallery: state.ranklistGalleries[index], badge: _getRanklistBadge(index)),
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              scrollCacheExtent: ScrollCacheExtent.pixels(2000),
            ).enableMouseDrag(withScrollBar: false).fadeIn(),
          ),
        ),
      ),
    );
  }

  Widget _buildPopularListDesc() {
    return const SliverPadding(
      padding: EdgeInsets.only(left: 10, right: 10, top: 8),
      sliver: SliverToBoxAdapter(
        child: _PopularListDesc(),
      ),
    );
  }

  Widget _buildPopular() {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: UIConfig.dashboardCardSize,
        child: GetBuilder<DashboardPageLogic>(
          id: logic.popularListId,
          builder: (_) => LoadingStateIndicator(
            loadingState: state.popularLoadingState,
            errorTapCallback: logic.loadPopular,
            successWidgetBuilder: () => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: state.popularGalleries.length,
              itemBuilder: (_, index) => EHDashboardCard(gallery: state.popularGalleries[index]),
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              scrollCacheExtent: ScrollCacheExtent.pixels(2000),
            ).enableMouseDrag(withScrollBar: false).fadeIn(),
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryDesc(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.only(left: 14, right: 14, top: 18, bottom: 6),
      sliver: SliverToBoxAdapter(
        child: _GalleryListDesc(
          actions: [
            LiquidGlassIconButton(
              size: 34,
              icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 16),
              onPressed: logic.handleTapFilterButton,
            ),
            const SizedBox(width: 8),
            LiquidGlassIconButton(
              size: 34,
              icon: const Icon(CupertinoIcons.arrow_clockwise, size: 16),
              onPressed: logic.handleClearAndRefresh,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGalleryBody(BuildContext context) {
    return GetBuilder<DashboardPageLogic>(
      id: logic.galleryListId,
      builder: (_) => buildGalleryCollection(context),
    );
  }

  String? _getRanklistBadge(int index) {
    switch (index) {
      case 0:
        return '🥇';
      case 1:
        return '🥈';
      case 2:
        return '🥉';
      default:
        return null;
    }
  }
}

class _RankListDesc extends StatelessWidget {
  const _RankListDesc({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          const IOS27IconBadge(icon: CupertinoIcons.chart_bar_fill, color: IOS27Palette.appleOrange, size: 24),
          const SizedBox(width: 8),
          Text(
            'ranklistBoard'.tr,
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, letterSpacing: -0.3, color: IOS27Palette.label(context)),
          ),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => const TapTabBarButtonNotification(Routes.ranklist).dispatch(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'seeAll'.tr,
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 2),
                Icon(CupertinoIcons.chevron_forward, size: 14, color: Theme.of(context).colorScheme.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PopularListDesc extends StatelessWidget {
  const _PopularListDesc({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          const IOS27IconBadge(icon: CupertinoIcons.flame_fill, color: IOS27Palette.applePink, size: 24),
          const SizedBox(width: 8),
          Text(
            'popular'.tr,
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, letterSpacing: -0.3, color: IOS27Palette.label(context)),
          ),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => const TapTabBarButtonNotification(Routes.popular).dispatch(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'seeAll'.tr,
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 2),
                Icon(CupertinoIcons.chevron_forward, size: 14, color: Theme.of(context).colorScheme.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryListDesc extends StatelessWidget {
  final List<Widget> actions;

  const _GalleryListDesc({Key? key, required this.actions}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const IOS27IconBadge(icon: CupertinoIcons.sparkles, color: IOS27Palette.appleBlueLight, size: 24),
        const SizedBox(width: 8),
        Text(
          'newest'.tr,
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, letterSpacing: -0.3, color: IOS27Palette.label(context)),
        ),
        const Spacer(),
        Row(mainAxisSize: MainAxisSize.min, children: actions),
      ],
    );
  }
}

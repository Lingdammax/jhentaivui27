import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/pages/layout/mobile_v2/mobile_layout_page_v2_logic.dart';
import 'package:jhentai/src/pages/layout/mobile_v2/notification/tap_menu_button_notification.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/service/log.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../config/ui_config.dart';
import '../../mixin/scroll_to_top_logic_mixin.dart';
import '../../mixin/scroll_to_top_page_mixin.dart';
import '../../mixin/scroll_to_top_state_mixin.dart';
import '../../widget/eh_gallery_collection.dart';
import '../../widget/loading_state_indicator.dart';
import 'base_page_logic.dart';
import 'base_page_state.dart';

abstract class BasePage<L extends BasePageLogic, S extends BasePageState> extends StatelessWidget with Scroll2TopPageMixin {
  /// For mobile layout v2
  final bool showMenuButton;
  final bool showJumpButton;
  final bool showFilterButton;
  final bool showScroll2TopButton;
  final bool showTitle;
  final String? name;

  const BasePage({
    Key? key,
    this.showMenuButton = false,
    this.showJumpButton = false,
    this.showFilterButton = false,
    this.showScroll2TopButton = false,
    this.showTitle = false,
    this.name,
  }) : super(key: key);

  L get logic;

  S get state;

  @override
  Scroll2TopLogicMixin get scroll2TopLogic => logic;

  @override
  Scroll2TopStateMixin get scroll2TopState => state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<L>(
      global: false,
      init: logic,
      builder: (_) => Scaffold(
        backgroundColor: UIConfig.backGroundColor(context),
        extendBodyBehindAppBar: true,
        appBar: showFilterButton || showJumpButton || showMenuButton || showTitle ? buildAppBar(context) : null,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Builder(
            builder: buildBody,
          ),
        ),
        floatingActionButton: showScroll2TopButton ? buildFloatingActionButton() : null,
      ),
    );
  }

  AppBar? buildAppBar(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final bool canPop = ModalRoute.of(context)?.canPop ?? false;
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      toolbarHeight: 52,
      automaticallyImplyLeading: false,
      leadingWidth: (showMenuButton || canPop) ? 58 : null,
      leading: showMenuButton
          ? Center(child: buildAppBarMenuButton(context))
          : canPop
              ? Center(
                  child: LiquidGlassIconButton(
                    size: 36,
                    icon: const Icon(CupertinoIcons.chevron_back, size: 19),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                )
              : null,
      title: showTitle && name != null
          ? Text(
              name!,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.35,
                color: IOS27Palette.label(context),
              ),
            )
          : null,
      centerTitle: true,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: IOS27Palette.groupedBackground(context).withValues(alpha: isDark ? 0.50 : 0.65),
              border: Border(
                bottom: BorderSide(
                  color: IOS27Palette.separator(context).withValues(alpha: 0.25),
                  width: 0.5,
                ),
              ),
            ),
          ),
        ),
      ),
      actions: [
        ValueListenableBuilder<bool>(
          valueListenable: MobileLayoutPageV2Logic.rightDrawerOpenNotifier,
          builder: (_, isRightDrawerOpen, child) => AnimatedOpacity(
            opacity: isRightDrawerOpen ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            child: IgnorePointer(
              ignoring: isRightDrawerOpen,
              child: child,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ...buildAppBarActions(),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildAppBarMenuButton(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: MobileLayoutPageV2Logic.leftDrawerOpenNotifier,
      builder: (_, isLeftDrawerOpen, child) => AnimatedOpacity(
        opacity: isLeftDrawerOpen ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: IgnorePointer(
          ignoring: isLeftDrawerOpen,
          child: child,
        ),
      ),
      child: LiquidGlassIconButton(
        size: 36,
        icon: const Icon(CupertinoIcons.sidebar_left, size: 18),
        onPressed: () => TapMenuButtonNotification().dispatch(context),
      ),
    );
  }

  List<Widget> buildAppBarActions() {
    return [
      if (showJumpButton && state.galleries.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.paperplane, size: 17),
            onPressed: logic.handleTapJumpButton,
          ),
        ),
      if (showFilterButton)
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 18),
            onPressed: logic.handleTapFilterButton,
          ),
        ),
    ];
  }

  Widget buildBody(BuildContext context) {
    return buildListBody(context);
  }

  Widget buildListBody(BuildContext context) {
    return GetBuilder<L>(
      id: logic.bodyId,
      global: false,
      init: logic,
      builder: (_) => state.galleries.isEmpty && state.loadingState != LoadingState.idle
          ? buildCenterStatusIndicator()
          : Builder(
              builder: (listContext) => NotificationListener<UserScrollNotification>(
                onNotification: logic.onUserScroll,
                child: EHWheelSpeedController(
                  controller: state.scrollController,
                  child: CustomScrollView(
                    key: state.pageStorageKey,
                    controller: state.scrollController,
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    scrollBehavior: UIConfig.scrollBehaviourWithScrollBarWithMouse,
                    slivers: <Widget>[
                      SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(listContext).top)),
                      buildPullDownIndicator(),
                      buildGalleryCollection(listContext),
                      buildLoadMoreIndicator(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget buildCenterStatusIndicator() {
    return Center(
      child: GetBuilder<L>(
        id: logic.loadingStateId,
        global: false,
        init: logic,
        builder: (_) => LoadingStateIndicator(
          loadingState: state.loadingState,
          errorTapCallback: () {
            log.info('CenterStatusIndicator errorTapCallback => loadMore');
            logic.loadMore();
          },
          noDataTapCallback: () {
            log.info('CenterStatusIndicator noDataTapCallback => loadMore');
            logic.loadMore();
          },
        ),
      ),
    );
  }

  Widget buildPullDownIndicator() {
    return CupertinoSliverRefreshControl(
      refreshTriggerPullDistance: UIConfig.refreshTriggerPullDistance,
      onRefresh: logic.handlePullDown,
    );
  }

  Widget buildLoadMoreIndicator() {
    return SliverPadding(
      padding: const EdgeInsets.only(top: 16, bottom: 104),
      sliver: SliverToBoxAdapter(
        child: GetBuilder<L>(
          id: logic.loadingStateId,
          global: false,
          init: logic,
          builder: (_) => LoadingStateIndicator(
            loadingState: state.loadingState,
            errorTapCallback: () {
              log.info('LoadMoreIndicator errorTapCallback => loadMore');
              logic.loadMore();
            },
          ),
        ),
      ),
    );
  }

  Widget buildGalleryCollection(BuildContext context) {
    return Obx(
      () => EHGalleryCollection(
        key: state.galleryCollectionKey,
        context: context,
        galleries: state.galleries,
        listMode: styleSetting.pageListMode[state.route] ?? styleSetting.listMode.value,
        loadingState: state.loadingState,
        handleTapCard: logic.handleTapGalleryCard,
        handleLongPressCard: (gallery, position) => logic.handleLongPressCard(context, gallery, position: position),
        handleSecondaryTapCard: (gallery, position) => logic.handleSecondaryTapCard(context, gallery, position: position),
        handleLoadMore: logic.loadMore,
      ),
    );
  }
}

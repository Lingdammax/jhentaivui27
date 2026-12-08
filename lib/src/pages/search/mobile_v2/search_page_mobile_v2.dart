import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/pages/search/mobile_v2/search_page_mobile_v2_logic.dart';
import 'package:jhentai/src/pages/search/mobile_v2/search_page_mobile_v2_state.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/setting/preference_setting.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/utils/uuid_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../service/quick_search_service.dart';
import '../../base/base_page.dart';
import '../mixin/search_page_mixin.dart';
import '../mixin/search_page_state_mixin.dart';
import '../quick_search/quick_search_page.dart';

class SearchPageMobileV2 extends BasePage<SearchPageMobileV2Logic, SearchPageMobileV2State>
    with SearchPageMixin<SearchPageMobileV2Logic, SearchPageMobileV2State> {
  final String tag = newUUID();
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey();
  SearchPageMobileV2({Key? key}) : super(key: key, showJumpButton: true, showScroll2TopButton: true) {
    logic = Get.put(SearchPageMobileV2Logic(), tag: tag);
    state = logic.state;
  }

  @override
  late final SearchPageMobileV2Logic logic;

  @override
  late final SearchPageMobileV2State state;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

    return GetBuilder<SearchPageMobileV2Logic>(
      global: false,
      init: logic,
      builder: (_) => Obx(
        () => Scaffold(
          key: scaffoldKey,
          extendBodyBehindAppBar: true,
          backgroundColor: IOS27Palette.groupedBackground(context),
          drawerScrimColor: Colors.black.withValues(alpha: isDark ? 0.26 : 0.16),
          appBar: buildAppBar(context),
          drawerEdgeDragWidth: preferenceSetting.drawerGestureEdgeWidth.value.toDouble(),
          endDrawer: _buildRightDrawer(context),
          endDrawerEnableOpenDragGesture: preferenceSetting.enableQuickSearchDrawerGesture.isTrue,
          body: Builder(
            builder: (bodyContext) => SafeArea(top: false, bottom: false, child: buildBody(bodyContext)),
          ),
          floatingActionButton: buildFloatingActionButton(),
          resizeToAvoidBottomInset: false,
        ),
      ),
    );
  }

  Widget _buildRightDrawer(BuildContext context) {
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

  @override
  AppBar? buildAppBar(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 52,
      leadingWidth: 56,
      leading: Center(
        child: LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.chevron_back, size: 19),
          onPressed: () => backRoute(currentRoute: Routes.mobileV2Search),
          onLongPress: () => untilRoute(currentRoute: Routes.mobileV2Search, predicate: (route) => route.isFirst),
        ),
      ),
      title: state.totalCount == null
          ? null
          : Text(
              state.totalCount!.toPrintString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      titleSpacing: 0,
      titleTextStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: IOS27Palette.label(context),
      ),
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: IOS27Palette.groupedBackground(context).withValues(alpha: isDark ? 0.50 : 0.65),
              border: Border(
                bottom: BorderSide(
                  color: IOS27Palette.separator(context).withValues(alpha: 0.30),
                  width: 0.5,
                ),
              ),
            ),
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
          child: buildSearchField(),
        ),
      ),
      actions: [
        ...buildActionButtons(compactSize: 34, spacing: 6),
        const SizedBox(width: 12),
      ],
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      children: [
        if (state.bodyType == SearchPageBodyType.suggestionAndHistory)
          GetBuilder<SearchPageMobileV2Logic>(
            id: logic.suggestionBodyId,
            global: false,
            init: logic,
            builder: (_) => state.inputGalleryUrl == null && state.inputGalleryImagePageUrl == null
                ? Expanded(child: buildSuggestionAndHistoryBody(context))
                : buildOpenGalleryArea(),
          )
        else if (state.hasSearched)
          Expanded(
            child: GetBuilder<SearchPageMobileV2Logic>(
              id: logic.galleryBodyId,
              global: false,
              init: logic,
              builder: (_) => super.buildBody(context),
            ),
          ),
      ],
    );
  }
}

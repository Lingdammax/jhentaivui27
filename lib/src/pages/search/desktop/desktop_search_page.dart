import 'package:collection/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/string_extension.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/fade_slide_widget.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../config/ui_config.dart';
import '../../../mixin/scroll_to_top_logic_mixin.dart';
import '../../../mixin/scroll_to_top_page_mixin.dart';
import '../../../mixin/scroll_to_top_state_mixin.dart';
import 'desktop_search_page_logic.dart';
import 'desktop_search_page_state.dart';
import 'desktop_search_page_tab_logic.dart';

class DesktopSearchPage extends StatelessWidget with Scroll2TopPageMixin {
  const DesktopSearchPage({Key? key}) : super(key: key);

  DesktopSearchPageLogic get logic => Get.put<DesktopSearchPageLogic>(DesktopSearchPageLogic(), permanent: true);

  DesktopSearchPageState get state => Get.find<DesktopSearchPageLogic>().state;

  @override
  Scroll2TopLogicMixin get scroll2TopLogic => logic;

  @override
  Scroll2TopStateMixin get scroll2TopState => state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DesktopSearchPageLogic>(
      global: false,
      init: logic,
      id: logic.pageId,
      builder: (_) => Scaffold(
        backgroundColor: IOS27Palette.groupedBackground(context),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              buildTabBar(),
              buildTabView(),
            ],
          ),
        ),
        floatingActionButton: buildFloatingActionButton(),
      ),
    );
  }

  Widget buildTabBar() {
    return GetBuilder<DesktopSearchPageLogic>(
      id: logic.tabBarId,
      builder: (controller) => Builder(
        builder: (context) => Container(
          height: 46,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: EHWheelSpeedController(
                  controller: state.tabController,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    controller: state.tabController,
                    children: _buildTabs(context),
                  ).enableMouseDrag(withScrollBar: false),
                ),
              ),
              const SizedBox(width: 8),
              LiquidGlassIconButton(
                size: 32,
                icon: const Icon(CupertinoIcons.add, size: 17),
                onPressed: () => logic.addNewTab(keyword: '', loadImmediately: false),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTabs(BuildContext context) {
    final bool canClose = state.tabLogics.length > 1;

    return state.tabLogics
        .mapIndexed<Widget>(
          (index, tabLogic) => FadeSlideWidget(
            key: ValueKey(tabLogic),
            show: true,
            animateWhenInitialization: true,
            enableOpacityTransition: false,
            slideCurve: Curves.easeOutCubic,
            axis: Axis.horizontal,
            duration: UIConfig.desktopSearchTabAnimationDuration,
            child: Padding(
              padding: EdgeInsets.only(right: index == state.tabLogics.length - 1 ? 0 : 6),
              child: GetBuilder<DesktopSearchPageTabLogic>(
                global: false,
                init: tabLogic,
                builder: (_) => FutureBuilder(
                  future: tabLogic.state.searchConfigInitCompleter.future,
                  builder: (_, __) => _SearchTab(
                    name: index == state.currentTabIndex
                        ? (tabLogic.state.totalCount != null
                            ? tabLogic.state.totalCount!.toPrintString()
                            : tabLogic.state.searchConfig.computeFullKeywords().defaultIfEmpty('${'tab'.tr} ${index + 1}'))
                        : tabLogic.state.searchConfig.computeFullKeywords().defaultIfEmpty('${'tab'.tr} ${index + 1}'),
                    selected: index == state.currentTabIndex,
                    canClose: canClose,
                    onTap: () => logic.handleTapTab(index),
                    onDelete: () => logic.deleteTab(index),
                  ),
                ),
              ),
            ),
          ),
        )
        .toList();
  }

  Widget buildTabView() {
    return GetBuilder<DesktopSearchPageLogic>(
      id: logic.tabViewId,
      builder: (_) => Expanded(
        key: state.tabViewKey,
        child: PageView(
          controller: state.pageController,
          physics: GetPlatform.isDesktop ? const NeverScrollableScrollPhysics() : null,
          onPageChanged: logic.onPageChanged,
          children: state.tabs,
        ),
      ),
    );
  }
}

/// Safari iOS 27 / iPadOS 27 capsule tab pill
class _SearchTab extends StatefulWidget {
  const _SearchTab({
    required this.name,
    required this.selected,
    required this.canClose,
    required this.onTap,
    required this.onDelete,
  });

  final String name;
  final bool selected;
  final bool canClose;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  bool _hovered = false;
  bool _closeHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final bool selected = widget.selected;

    final Color bgColor = selected
        ? (isDark ? Colors.white.withValues(alpha: 0.16) : IOS27Palette.lightCardSurface)
        : (_hovered
            ? (isDark ? Colors.white.withValues(alpha: 0.09) : Colors.black.withValues(alpha: 0.06))
            : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.035)));

    final Color borderColor = selected
        ? (isDark ? Colors.white.withValues(alpha: 0.22) : Colors.black.withValues(alpha: 0.08))
        : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: 152,
          height: 32,
          padding: const EdgeInsets.only(left: 11, right: 6),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
            border: Border.all(color: borderColor, width: 0.5),
            boxShadow: selected && !isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                CupertinoIcons.search,
                size: 13,
                color: selected ? accent : IOS27Palette.tertiaryLabel(context),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: -0.15,
                    color: selected ? IOS27Palette.label(context) : IOS27Palette.secondaryLabel(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              MouseRegion(
                cursor: widget.canClose ? SystemMouseCursors.click : SystemMouseCursors.basic,
                onEnter: (_) => setState(() => _closeHovered = true),
                onExit: (_) => setState(() => _closeHovered = false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onDelete();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _closeHovered && widget.canClose
                          ? (isDark ? Colors.white.withValues(alpha: 0.16) : Colors.black.withValues(alpha: 0.08))
                          : Colors.transparent,
                    ),
                    child: Icon(
                      CupertinoIcons.xmark,
                      size: 11,
                      color: widget.canClose
                          ? (selected ? IOS27Palette.label(context) : IOS27Palette.secondaryLabel(context))
                          : IOS27Palette.tertiaryLabel(context).withValues(alpha: 0.45),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_resizable_container/flutter_resizable_container.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/pages/home_page.dart';
import 'package:jhentai/src/pages/layout/desktop/desktop_home_page.dart';
import 'package:jhentai/src/pages/layout/desktop/desktop_layout_page_state.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../config/ui_config.dart';
import '../../../routes/routes.dart';
import '../../../service/windows_service.dart';
import '../../../setting/preference_setting.dart';
import '../../blank_page.dart';
import 'desktop_layout_page_logic.dart';

class DesktopLayoutPage extends StatelessWidget {
  final DesktopLayoutPageLogic logic = Get.put(DesktopLayoutPageLogic(), permanent: true);
  final DesktopLayoutPageState state = Get.find<DesktopLayoutPageLogic>().state;

  DesktopLayoutPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _leftTabBar(context),
        Expanded(
          child: _buildDoubleColumn(context),
        ),
      ],
    );
  }

  Widget _leftTabBar(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    return Material(
      color: IOS27Palette.groupedBackground(context),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 4, 12),
          child: LiquidGlassContainer(
            width: 56,
            borderRadius: 28,
            blurSigma: 24,
            refraction: 12,
            chromatic: 1.4,
            tintOpacity: isDark ? 0.48 : 0.64,
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: GetBuilder<DesktopLayoutPageLogic>(
              id: logic.tabBarId,
              builder: (_) => ScrollConfiguration(
                behavior: UIConfig.scrollBehaviourWithoutScrollBarWithMouse,
                child: ListView.builder(
                  controller: state.leftTabBarScrollController,
                  itemCount: state.icons.length,
                  itemExtent: 52,
                  itemBuilder: _tabBarIcon,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBarIcon(BuildContext context, int index) {
    final bool selected = state.selectedTabIndex == index;
    final bool hovered = state.hoveringTabIndex == index;
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return Tooltip(
      message: state.icons[index].name.name.tr,
      preferBelow: false,
      waitDuration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: IOS27Palette.elevatedSurface(context).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: IOS27Palette.separator(context).withValues(alpha: 0.35),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      textStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: IOS27Palette.label(context),
      ),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => logic.updateHoveringTabIndex(index),
        onExit: (_) => logic.updateHoveringTabIndex(null),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            logic.handleTapTabBarButton(index);
          },
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: selected
                    ? accent.withValues(alpha: isDark ? 0.90 : 0.92)
                    : hovered
                        ? (isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06))
                        : Colors.transparent,
                border: selected
                    ? Border.all(
                        color: Colors.white.withValues(alpha: isDark ? 0.25 : 0.30),
                        width: 0.6,
                      )
                    : null,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: isDark ? 0.35 : 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: IconTheme.merge(
                data: IconThemeData(
                  color: selected ? Colors.white : IOS27Palette.secondaryLabel(context),
                ),
                child: selected ? state.icons[index].selectedIcon : state.icons[index].unselectedIcon,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDoubleColumn(BuildContext context) {
    return Scaffold(
      backgroundColor: IOS27Palette.groupedBackground(context),
      body: ResizableContainer(
        direction: Axis.horizontal,
        controller: logic.resizableController,
        children: [
          /// same as tablet layout, each column only keeps the safe area of the screen edge it touches,
          /// and the left column is next to the tab bar instead of the screen edge
          ResizableChild(
            child: MediaQuery.removePadding(context: context, removeLeft: true, removeRight: true, child: _leftColumn()),
            size: ResizableSize.ratio(windowService.leftColumnWidthRatio),
            minSize: 100,
          ),
          ResizableChild(
            child: MediaQuery.removePadding(context: context, removeLeft: true, child: _rightColumn()),
            size: ResizableSize.ratio(1 - windowService.leftColumnWidthRatio),
            minSize: 100,
          ),
        ],
        divider: ResizableDivider(
          thickness: 0.75,
          size: 6,
          color: UIConfig.layoutDividerColor(context),
        ),
      ),
    );
  }

  Widget _leftColumn() {
    return Navigator(
      key: Get.nestedKey(left),
      observers: [GetObserver(null, leftRouting)],
      onGenerateInitialRoutes: (_, __) => [
        GetPageRoute(
          settings: const RouteSettings(name: Routes.desktopHome),
          page: () => DesktopHomePage(),
          popGesture: false,
          transition: Transition.fadeIn,
          showCupertinoParallax: false,
        ),
      ],
      onGenerateRoute: (settings) {
        Get.routing.args = settings.arguments;
        Get.parameters = Get.routeTree.matchRoute(settings.name!).parameters;
        return GetPageRoute(
          settings: settings,

          /// setting name may include path params
          page: Routes.pages.firstWhere((page) => settings.name!.split('?')[0] == page.name).page,

          popGesture: preferenceSetting.enableSwipeBackGesture.isTrue,
          transition: Transition.fadeIn,
          transitionDuration: UIConfig.defaultPageRouteTransitionDuration,
        );
      },
    );
  }

  Widget _rightColumn() {
    return Navigator(
      key: Get.nestedKey(right),
      observers: [GetObserver(null, rightRouting)],
      onGenerateInitialRoutes: (_, __) => [
        GetPageRoute(
          settings: const RouteSettings(name: Routes.blank),
          page: () => const BlankPage(),
          popGesture: false,
          transition: Transition.fadeIn,
          showCupertinoParallax: false,
        ),
      ],
      onGenerateRoute: (settings) {
        Get.routing.args = settings.arguments;
        Get.parameters = Get.routeTree.matchRoute(settings.name!).parameters;
        return GetPageRoute(
          settings: settings,

          /// setting name may include path params
          page: Routes.pages.firstWhere((page) => settings.name!.split('?')[0] == page.name).page,

          /// do not use swipe back in tablet layout!
          popGesture: false,
          transition: Transition.fadeIn,
          transitionDuration: UIConfig.defaultPageRouteTransitionDuration,
          showCupertinoParallax: false,
        );
      },
    );
  }
}

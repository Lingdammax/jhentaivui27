import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/pages/gallery/dashboard/simple/simple_dashboard_page_logic.dart';
import 'package:jhentai/src/pages/gallery/dashboard/simple/simple_dashboard_page_state.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../../routes/routes.dart';
import '../../../../utils/route_util.dart';
import '../../../base/base_page.dart';
import '../../../layout/mobile_v2/mobile_layout_page_v2_state.dart';

/// For mobile v2 layout
class SimpleDashboardPage extends BasePage {
  const SimpleDashboardPage({Key? key})
      : super(
          key: key,
          showMenuButton: true,
          showTitle: true,
          showScroll2TopButton: true,
        );

  @override
  String get name => 'home'.tr;

  @override
  SimpleDashboardPageLogic get logic => Get.put<SimpleDashboardPageLogic>(SimpleDashboardPageLogic(), permanent: true);

  @override
  SimpleDashboardPageState get state => Get.find<SimpleDashboardPageLogic>().state;

  @override
  List<Widget> buildAppBarActions() {
    return [
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 17),
          onPressed: logic.handleTapFilterButton,
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.search, size: 17),
          onPressed: () => toRoute(Routes.mobileV2Search),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(right: 4),
        child: LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.ellipsis, size: 17),
          onPressed: () => MobileLayoutPageV2State.scaffoldKey.currentState?.openEndDrawer(),
        ),
      ),
    ];
  }
}

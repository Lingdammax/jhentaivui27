import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../base/base_page.dart';
import 'history_page_logic.dart';
import 'history_page_state.dart';

class HistoryPage extends BasePage {
  const HistoryPage({
    Key? key,
    bool showMenuButton = false,
    bool showTitle = false,
    String? name,
  }) : super(
          key: key,
          showMenuButton: showMenuButton,
          showTitle: showTitle,
          showJumpButton: true,
          showScroll2TopButton: true,
          name: name,
        );

  @override
  HistoryPageLogic get logic => Get.put<HistoryPageLogic>(HistoryPageLogic(), permanent: true);

  @override
  HistoryPageState get state => Get.find<HistoryPageLogic>().state;

  @override
  List<Widget> buildAppBarActions() {
    return [
      Padding(
        padding: EdgeInsets.only(right: state.galleries.isNotEmpty ? 6 : 4),
        child: LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.trash, size: 17),
          onPressed: logic.handleTapDeleteButton,
        ),
      ),
      ...super.buildAppBarActions(),
    ];
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/pages/base/base_page.dart';
import 'package:jhentai/src/pages/ranklist/ranklist_page_logic.dart';
import 'package:jhentai/src/pages/ranklist/ranklist_page_state.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

class RanklistPage extends BasePage {
  const RanklistPage({
    Key? key,
    bool showMenuButton = false,
    bool showTitle = true,
    bool showScroll2TopButton = true,
    String? name,
  }) : super(
          key: key,
          showMenuButton: showMenuButton,
          showTitle: showTitle,
          showJumpButton: true,
          showScroll2TopButton: showScroll2TopButton,
          name: name,
        );

  @override
  String get name => '${state.ranklistType.name.tr} ${super.name ?? 'ranklist'.tr}';

  @override
  RanklistPageLogic get logic => Get.put<RanklistPageLogic>(RanklistPageLogic(), permanent: true);

  @override
  RanklistPageState get state => Get.find<RanklistPageLogic>().state;

  @override
  List<Widget> buildAppBarActions() {
    return [
      ...super.buildAppBarActions(),
      Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Builder(
          builder: (btnContext) => LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.ellipsis, size: 18),
            onPressed: () => _showRanklistMenu(btnContext),
          ),
        ),
      ),
    ];
  }

  Future<void> _showRanklistMenu(BuildContext btnContext) async {
    final RenderBox? button = btnContext.findRenderObject() as RenderBox?;
    final RenderBox? overlay = Navigator.of(btnContext).overlay?.context.findRenderObject() as RenderBox?;
    if (button == null || overlay == null) {
      return;
    }

    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset(0, button.size.height + 6), ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(const Offset(0, 6)), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    final Color accent = Theme.of(btnContext).colorScheme.primary;

    final RanklistType? selected = await showMenu<RanklistType>(
      context: btnContext,
      position: position,
      color: IOS27Palette.elevatedSurface(btnContext),
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: IOS27Palette.separator(btnContext).withValues(alpha: 0.35),
          width: 0.5,
        ),
      ),
      initialValue: state.ranklistType,
      items: RanklistType.values.map((type) {
        final bool active = type == state.ranklistType;
        return PopupMenuItem<RanklistType>(
          value: type,
          height: 40,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                child: active ? Icon(CupertinoIcons.check_mark, size: 16, color: accent) : null,
              ),
              const SizedBox(width: 6),
              Text(
                type.name.tr,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? accent : IOS27Palette.label(btnContext),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );

    if (selected != null) {
      logic.handleChangeRanklist(selected);
    }
  }
}

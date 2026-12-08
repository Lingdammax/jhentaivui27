import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_draggable_gridview/flutter_draggable_gridview.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/extension/string_extension.dart';
import 'package:jhentai/src/model/gallery_image.dart';
import 'package:jhentai/src/service/super_resolution_service.dart';
import 'package:jhentai/src/widget/eh_image.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';

import '../../../../mixin/scroll_to_top_logic_mixin.dart';
import '../../../../mixin/scroll_to_top_page_mixin.dart';
import '../../../../mixin/scroll_to_top_state_mixin.dart';
import '../../../../setting/style_setting.dart';
import '../../download_base_page.dart';
import 'grid_download_page_logic_mixin.dart';
import 'grid_download_page_service_mixin.dart';
import 'grid_download_page_state_mixin.dart';

mixin GridBasePage on StatelessWidget implements Scroll2TopPageMixin {
  DownloadPageGalleryType get galleryType;

  GridBasePageLogic get logic;

  GridBasePageState get state;

  @override
  Scroll2TopLogicMixin get scroll2TopLogic => logic;

  @override
  Scroll2TopStateMixin get scroll2TopState => state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: buildAppBar(context),
      body: Builder(builder: buildBody),
      floatingActionButton: buildFloatingActionButton(),
      bottomNavigationBar: buildGridBottomAppBar(context),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return buildDownloadGlassAppBar(
      context,
      leading: buildDownloadLeadingButton(context),
      title: DownloadPageSegmentControl(galleryType: galleryType),
      actions: buildAppBarActions(context),
    );
  }

  Widget buildBody(BuildContext context) {
    return GetBuilder<GridBasePageServiceMixin>(
      global: false,
      init: logic.galleryService,
      id: logic.galleryService.galleryCountChangedId,
      builder: (_) => GetBuilder<GridBasePageLogic>(
        global: false,
        init: logic,
        id: logic.bodyId,
        builder: (_) => NotificationListener<UserScrollNotification>(
          onNotification: logic.onUserScroll,
          child: EHWheelSpeedController(
            controller: state.scrollController,
            child: Obx(
              () => DraggableGridViewBuilder(
                key: PageStorageKey(state.currentGroup),
                controller: state.scrollController,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 12, 14, 108),
                children: getChildren(context),
                dragFeedback: (List<DraggableGridItem> list, int index) {
                  return SizedBox(
                    width: 150,
                    height: 200,
                    child: Center(child: DefaultTextStyle(style: DefaultTextStyle.of(context).style, child: list[index].child)),
                  );
                },
                dragPlaceHolder: (_, __) {
                  final Color accent = Theme.of(context).colorScheme.primary;
                  return PlaceHolderWidget(
                    child: Container(
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
                        border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.2),
                      ),
                    ),
                  );
                },
                dragCompletion: (_, int beforeIndex, int afterIndex) async {
                  if (state.isAtRoot) {
                    await logic.saveGroupOrderAfterDrag(beforeIndex, afterIndex);
                  } else {
                    await logic.saveGalleryOrderAfterDrag(beforeIndex - 1, afterIndex - 1);
                  }
                },
                gridDelegate: state.isAtRoot
                    ? styleSetting.crossAxisCountInGridDownloadPageForGroup.value == null
                        ? const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: UIConfig.downloadPageGridViewCardWidth,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 12,
                            childAspectRatio: UIConfig.downloadPageGridViewCardAspectRatio,
                          )
                        : SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: styleSetting.crossAxisCountInGridDownloadPageForGroup.value!,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 12,
                            childAspectRatio: UIConfig.downloadPageGridViewCardAspectRatio,
                          )
                    : styleSetting.crossAxisCountInGridDownloadPageForGallery.value == null
                        ? const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: UIConfig.downloadPageGridViewCardWidth,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 12,
                            childAspectRatio: UIConfig.downloadPageGridViewCardAspectRatio,
                          )
                        : SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: styleSetting.crossAxisCountInGridDownloadPageForGallery.value!,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 12,
                            childAspectRatio: UIConfig.downloadPageGridViewCardAspectRatio,
                          ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> buildAppBarActions(BuildContext context) {
    return [];
  }

  Widget? buildGridBottomAppBar(BuildContext context) {
    return null;
  }

  List<DraggableGridItem> getChildren(BuildContext context) {
    if (state.isAtRoot) {
      return state.allRootGroups
          .map((groupName) => DraggableGridItem(
                child: groupBuilder(context, groupName, state.inEditMode),
                isDraggable: state.inEditMode,
              ))
          .toList();
    }

    DraggableGridItem returnWidget = DraggableGridItem(
      child: ReturnWidget(
        onTap: () {
          state.inEditMode = false;
          logic.backGroup();
        },
      ),
    );

    List<DraggableGridItem> galleryWidgets = state.currentGalleryObjects
        .map(
          (gallery) => DraggableGridItem(
            child: GetBuilder<GridBasePageLogic>(
              global: false,
              init: logic,
              id: '${logic.galleryId}::${gallery.gid}',
              builder: (_) => galleryBuilder(context, gallery, state.inEditMode),
            ),
            isDraggable: state.inEditMode,
          ),
        )
        .toList();

    return [returnWidget, ...galleryWidgets];
  }

  GridGroup groupBuilder(BuildContext context, String groupName, bool inEditMode);

  Widget galleryBuilder(BuildContext context, covariant Object gallery, bool inEditMode);

  Widget buildGroupInnerImage(GalleryImage image) {
    return EHImage.autoLayout(
      galleryImage: image,
      fit: BoxFit.cover,
      borderRadius: BorderRadius.circular(10),
      maxBytes: 2 * 1024 * 1024,
    );
  }

  Widget buildGalleryImage(GalleryImage image) {
    return EHImage.autoLayout(
      galleryImage: image,
      fit: BoxFit.cover,
      forceFadeIn: true,
      borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
      maxBytes: 2 * 1024 * 1024,
    );
  }
}

class ReturnWidget extends StatelessWidget {
  final VoidCallback onTap;

  const ReturnWidget({Key? key, required this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: buildDownloadCardDecoration(context),
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(CupertinoIcons.arrow_turn_up_left, size: 22, color: accent),
            ),
            const SizedBox(height: 10),
            Text(
              '/..',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: IOS27Palette.secondaryLabel(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GridGallery extends StatelessWidget {
  final String title;
  final Widget widget;
  final bool parseFromBot;
  final bool isOriginal;
  final bool selected;
  final int? gid;
  final SuperResolutionType? superResolutionType;
  final VoidCallback? onTapWidget;
  final VoidCallback? onTapTitle;
  final void Function(Offset globalPosition)? onLongPress;
  final void Function(Offset globalPosition)? onSecondTap;
  final VoidCallback? onTertiaryTap;

  const GridGallery({
    Key? key,
    required this.title,
    required this.widget,
    required this.parseFromBot,
    required this.isOriginal,
    this.selected = false,
    this.gid,
    this.superResolutionType,
    this.onTapWidget,
    this.onTapTitle,
    this.onLongPress,
    this.onSecondTap,
    this.onTertiaryTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapWidget,
      onLongPressStart: onLongPress == null ? null : (details) => onLongPress!(details.globalPosition),
      onSecondaryTapDown: onSecondTap == null ? null : (details) => onSecondTap!(details.globalPosition),
      onTertiaryTapDown: (_) => onTertiaryTap?.call(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: buildDownloadCardDecoration(context, selected: selected),
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    widget,
                    buildChips(context),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: onTapTitle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Center(
                  child: Text(
                    title.breakWord,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.2,
                      color: IOS27Palette.label(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayChip({Widget? child, String? label, bool strikeThrough = false, EdgeInsetsGeometry margin = EdgeInsets.zero}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      margin: margin,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 0.5),
      ),
      child: child ??
          Text(
            label ?? '',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.1,
              decoration: strikeThrough ? TextDecoration.lineThrough : null,
            ),
          ),
    );
  }

  Positioned buildChips(BuildContext context) {
    return Positioned(
      bottom: 6,
      right: 6,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (parseFromBot)
            _buildOverlayChip(
              margin: const EdgeInsets.only(right: 4),
              child: const Icon(CupertinoIcons.sparkles, size: 11, color: Colors.white),
            ),
          if (gid != null && superResolutionType != null)
            GetBuilder<SuperResolutionService>(
              id: '${SuperResolutionService.superResolutionId}::$gid',
              builder: (_) {
                SuperResolutionInfo? superResolutionInfo = superResolutionService.get(gid!, superResolutionType!);
                if (superResolutionInfo == null) {
                  return const SizedBox();
                }
                final String text = superResolutionInfo.status == SuperResolutionStatus.paused
                    ? 'AI'
                    : superResolutionInfo.status == SuperResolutionStatus.success
                        ? 'AI'
                        : 'AI(${superResolutionInfo.imageStatuses.fold<int>(0, (previousValue, element) => previousValue + (element == SuperResolutionStatus.success ? 1 : 0))}/${superResolutionInfo.imageStatuses.length})';
                return _buildOverlayChip(
                  label: text,
                  strikeThrough: superResolutionInfo.status == SuperResolutionStatus.paused,
                  margin: const EdgeInsets.only(right: 4),
                );
              },
            ),
          if (isOriginal)
            _buildOverlayChip(label: 'original'.tr),
        ],
      ),
    );
  }
}

class GridGroup extends StatelessWidget {
  static const int maxWidgetCount = 4;

  final String groupName;
  final int? contentSize;
  final List<Widget> widgets;
  final VoidCallback? onTap;
  final IconData? emptyIcon;
  final void Function(Offset globalPosition)? onLongPress;
  final void Function(Offset globalPosition)? onSecondTap;

  const GridGroup({
    Key? key,
    required this.groupName,
    required this.contentSize,
    required this.widgets,
    this.onTap,
    this.emptyIcon,
    this.onLongPress,
    this.onSecondTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onSecondaryTapDown: onSecondTap == null ? null : (details) => onSecondTap!(details.globalPosition),
      onLongPressStart: onLongPress == null ? null : (details) => onLongPress!(details.globalPosition),
      child: Container(
        decoration: buildDownloadCardDecoration(context),
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.50 : 0.65),
                  borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
                ),
                padding: const EdgeInsets.all(UIConfig.downloadPageGridViewGroupPadding),
                child: widgets.isEmpty
                    ? Center(
                        child: Icon(
                          emptyIcon ?? CupertinoIcons.folder_fill,
                          size: 34,
                          color: accent.withValues(alpha: 0.78),
                        ),
                      )
                    : Column(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(child: _buildInnerImage(0)),
                                Expanded(child: _buildInnerImage(1).marginOnly(left: UIConfig.downloadPageGridViewGroupPadding)),
                              ],
                            ),
                          ),
                          const SizedBox(height: UIConfig.downloadPageGridViewGroupPadding),
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(child: _buildInnerImage(2)),
                                Expanded(child: _buildInnerImage(3).marginOnly(left: UIConfig.downloadPageGridViewGroupPadding)),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                '$groupName${contentSize == null ? '' : ' ($contentSize)'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: IOS27Palette.label(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInnerImage(int index) {
    if (widgets.length <= index) {
      return const SizedBox();
    }
    return widgets[index];
  }
}

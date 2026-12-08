import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/service/local_gallery_service.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/widget/fade_slide_widget.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';
import 'package:path/path.dart' as p;

import '../../../../config/ui_config.dart';
import '../../../../mixin/scroll_to_top_logic_mixin.dart';
import '../../../../mixin/scroll_to_top_page_mixin.dart';
import '../../../../mixin/scroll_to_top_state_mixin.dart';
import '../../../../utils/toast_util.dart';
import '../../../../widget/eh_image.dart';
import '../../../../widget/eh_wheel_speed_controller.dart';
import '../../download_base_page.dart';
import 'local_gallery_list_page_logic.dart';
import 'local_gallery_list_page_state.dart';

class LocalGalleryListPage extends StatelessWidget with Scroll2TopPageMixin {
  LocalGalleryListPage({Key? key}) : super(key: key);

  final LocalGalleryListPageLogic logic = Get.put(LocalGalleryListPageLogic(), permanent: true);
  final LocalGalleryListPageState state = Get.find<LocalGalleryListPageLogic>().state;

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
      body: buildBody(),
      floatingActionButton: buildFloatingActionButton(),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    final Widget helpButton = LiquidGlassIconButton(
      size: 36,
      icon: const Icon(CupertinoIcons.question_circle, size: 19),
      onPressed: () => toast((GetPlatform.isIOS || GetPlatform.isMacOS) ? 'localGalleryHelpInfo4iOSAndMacOS'.tr : 'localGalleryHelpInfo'.tr, isShort: false),
    );
    final Widget? navLeading = buildDownloadLeadingButton(context);

    return buildDownloadGlassAppBar(
      context,
      leading: styleSetting.isInV2Layout ? navLeading : helpButton,
      title: const DownloadPageSegmentControl(galleryType: DownloadPageGalleryType.local),
      actions: [
        if (styleSetting.isInV2Layout) helpButton,
        buildDownloadGlassPopupMenu<int>(
          context,
          itemBuilder: (context) {
            return [
              buildDownloadPopupMenuItem(context, value: 0, icon: CupertinoIcons.square_grid_2x2, label: 'switch2GridMode'.tr),
              buildDownloadPopupMenuItem(context, value: 1, icon: CupertinoIcons.refresh, label: 'refresh'.tr),
            ];
          },
          onSelected: (value) {
            if (value == 0) {
              DownloadPageBodyTypeChangeNotification(bodyType: DownloadPageBodyType.grid).dispatch(context);
            }
            if (value == 1) {
              logic.handleRefreshLocalGallery();
            }
          },
        ),
      ],
    );
  }

  Widget buildBody() {
    return Builder(
      builder: (context) => GetBuilder<LocalGalleryService>(
        id: localGalleryService.galleryCountChangedId,
        builder: (_) => GetBuilder<LocalGalleryListPageLogic>(
          id: logic.bodyId,
          builder: (_) => LoadingStateIndicator(
            loadingState: localGalleryService.loadingState,
            successWidgetBuilder: () => NotificationListener<UserScrollNotification>(
              onNotification: logic.onUserScroll,
              child: EHWheelSpeedController(
                controller: state.scrollController,
                child: ListView.builder(
                  controller: state.scrollController,
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 108),
                  itemCount: logic.computeItemCount(),
                  itemBuilder: (context, index) {
                    if (logic.isAtRootPath) {
                      return rootDirectoryItemBuilder(context, index);
                    }

                    if (index == 0) {
                      return parentDirectoryItemBuilder(context);
                    }

                    index--;

                    if (index < logic.computeCurrentDirectoryCount()) {
                      return childDirectoryItemBuilder(context, index);
                    }

                    return galleryItemBuilder(context, index - logic.computeCurrentDirectoryCount());
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget rootDirectoryItemBuilder(BuildContext context, int index) {
    String childPath = logic.computeChildPath(index);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => logic.pushRoute(childPath),
        child: _buildDirectory(
          context,
          logic.isAtRootPath ? childPath : p.relative(childPath, from: state.currentPath),
          CupertinoIcons.tray_full_fill,
          showChevron: true,
        ),
      ),
    );
  }

  Widget parentDirectoryItemBuilder(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: logic.backRoute,
        child: _buildDirectory(context, '/..', CupertinoIcons.arrow_turn_up_left),
      ),
    );
  }

  Widget childDirectoryItemBuilder(BuildContext context, int index) {
    String childPath = logic.computeChildPath(index);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => logic.pushRoute(childPath),
        child: _buildDirectory(
          context,
          logic.isAtRootPath ? childPath : p.relative(childPath, from: state.currentPath),
          CupertinoIcons.folder_fill,
          showChevron: true,
        ),
      ),
    );
  }

  Widget _buildDirectory(BuildContext context, String displayPath, IconData iconData, {bool showChevron = false}) {
    return buildDownloadGroupCapsule(
      context,
      icon: iconData,
      title: logic.transformDisplayPath(displayPath),
      trailing: showChevron
          ? Icon(CupertinoIcons.chevron_forward, size: 15, color: IOS27Palette.tertiaryLabel(context))
          : null,
    );
  }

  Widget galleryItemBuilder(BuildContext context, int index) {
    LocalGallery gallery = localGalleryService.path2GalleryDir[state.currentPath]![index];

    return Slidable(
      key: Key(gallery.title),
      endActionPane: _buildEndActionPane(context, gallery),
      child: GestureDetector(
        onSecondaryTapDown: (details) => logic.showBottomSheet(gallery, context, position: details.globalPosition),
        onLongPressStart: (details) => logic.showBottomSheet(gallery, context, position: details.globalPosition),
        child: FadeSlideWidget(
          show: !state.removedGalleryTitles.contains(gallery.title),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: _buildGallery(gallery, context),
          ),
          afterAnimation: (bool show, bool isInit) {
            if (!show && !isInit) {
              Get.engine.addPostFrameCallback(
                (_) => localGalleryService.deleteGallery(gallery, state.currentPath),
              );
              state.removedGalleryTitles.remove(gallery.title);
            }
          },
        ),
      ),
    );
  }

  ActionPane _buildEndActionPane(BuildContext context, LocalGallery gallery) {
    return ActionPane(
      motion: const DrawerMotion(),
      extentRatio: 0.18,
      children: [
        SlidableAction(
          icon: CupertinoIcons.trash,
          foregroundColor: IOS27Palette.appleRed(context),
          backgroundColor: IOS27Palette.cardSurface(context),
          borderRadius: BorderRadius.circular(16),
          onPressed: (BuildContext context) => logic.handleRemoveItem(gallery),
        ),
      ],
    );
  }

  Widget _buildGallery(LocalGallery gallery, BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => logic.goToReadPage(gallery),
      child: Container(
        height: UIConfig.downloadPageCardHeight + 8,
        decoration: buildDownloadCardDecoration(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
          child: Row(
            children: [
              _buildCover(gallery, context),
              Expanded(child: _buildInfo(context, gallery)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCover(LocalGallery gallery, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: EHImage(
        galleryImage: gallery.cover,
        containerWidth: UIConfig.downloadPageCoverWidth - 10,
        containerHeight: UIConfig.downloadPageCardHeight - 4,
        borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
        fit: BoxFit.cover,
        maxBytes: 2 * 1024 * 1024,
      ),
    );
  }

  Widget _buildInfo(BuildContext context, LocalGallery gallery) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          gallery.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: UIConfig.downloadPageCardTitleSize,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.25,
            height: 1.25,
            color: IOS27Palette.label(context),
          ),
        ),
      ],
    ).paddingOnly(left: 4, right: 12, top: 10, bottom: 8);
  }
}

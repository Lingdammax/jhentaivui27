import 'dart:math';

import 'package:blur/blur.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/mixin/scroll_to_top_page_mixin.dart';
import 'package:jhentai/src/pages/download/grid/gallery/gallery_grid_download_page_state.dart';
import 'package:jhentai/src/pages/download/mixin/basic/multi_select/multi_select_download_page_logic_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/basic/multi_select/multi_select_download_page_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/basic/multi_select/multi_select_download_page_state_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/gallery/gallery_download_page_logic_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/gallery/gallery_download_page_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/gallery/gallery_download_page_state_mixin.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/service/super_resolution_service.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

import '../../../../config/ui_config.dart';
import '../../../../model/gallery_image.dart';
import '../../../../service/gallery_download/gallery_download_service.dart';
import '../../download_base_page.dart';
import '../mixin/grid_download_page_mixin.dart';
import 'gallery_grid_download_page_logic.dart';

class GalleryGridDownloadPage extends StatelessWidget with Scroll2TopPageMixin, MultiSelectDownloadPageMixin, GalleryDownloadPageMixin, GridBasePage {
  GalleryGridDownloadPage({Key? key}) : super(key: key);

  @override
  final DownloadPageGalleryType galleryType = DownloadPageGalleryType.download;
  @override
  final GalleryGridDownloadPageLogic logic = Get.put<GalleryGridDownloadPageLogic>(GalleryGridDownloadPageLogic(), permanent: true);
  @override
  final GalleryGridDownloadPageState state = Get.find<GalleryGridDownloadPageLogic>().state;

  @override
  GalleryDownloadPageLogicMixin get galleryDownloadPageLogic => logic;

  @override
  GalleryDownloadPageStateMixin get galleryDownloadPageState => state;

  @override
  MultiSelectDownloadPageLogicMixin get multiSelectDownloadPageLogic => logic;

  @override
  MultiSelectDownloadPageStateMixin get multiSelectDownloadPageState => state;

  @override
  List<Widget> buildAppBarActions(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    return [
      GetBuilder<GalleryGridDownloadPageLogic>(
        global: false,
        init: logic,
        id: logic.editButtonId,
        builder: (_) => LiquidGlassIconButton(
          size: 36,
          tintColor: state.inEditMode ? accent.withValues(alpha: isDark ? 0.34 : 0.22) : null,
          icon: Icon(
            state.inEditMode ? CupertinoIcons.checkmark_alt : CupertinoIcons.arrow_up_arrow_down,
            size: 17,
            color: state.inEditMode ? accent : null,
          ),
          onPressed: logic.toggleEditMode,
        ),
      ),
      buildDownloadGlassPopupMenu<int>(
        context,
        itemBuilder: (context) {
          return [
            buildDownloadPopupMenuItem(context, value: 0, icon: CupertinoIcons.list_bullet, label: 'switch2ListMode'.tr),
            buildDownloadPopupMenuItem(context, value: 1, icon: CupertinoIcons.checkmark_alt_circle, label: 'multiSelect'.tr),
            buildDownloadPopupMenuItem(context, value: 2, icon: CupertinoIcons.play_fill, label: 'resumeAllTasks'.tr),
            buildDownloadPopupMenuItem(context, value: 3, icon: CupertinoIcons.pause_fill, label: 'pauseAllTasks'.tr),
            buildDownloadPopupMenuItem(context, value: 4, icon: CupertinoIcons.search, label: 'search'.tr),
          ];
        },
        onSelected: (value) {
          if (value == 0) {
            DownloadPageBodyTypeChangeNotification(bodyType: DownloadPageBodyType.list).dispatch(context);
          }
          if (value == 1) {
            if (state.inEditMode) {
              return;
            }
            logic.enterSelectMode();
          }
          if (value == 2) {
            logic.handleResumeAllTasks();
          }
          if (value == 3) {
            logic.handlePauseAllTasks();
          }
          if (value == 4) {
            toRoute(Routes.downloadSearch);
          }
        },
      ),
    ];
  }

  @override
  Widget? buildGridBottomAppBar(BuildContext context) {
    return buildBottomAppBar();
  }

  @override
  GridGroup groupBuilder(BuildContext context, String groupName, bool inEditMode) {
    List<GalleryDownloadInfo> galleries = state.galleryObjectsWithGroup(groupName);
    return GridGroup(
      groupName: groupName,
      contentSize: galleries.length,
      widgets: galleries
          .sublist(0, min(GridGroup.maxWidgetCount, galleries.length))
          .map(
            (gallery) => GetBuilder<GalleryDownloadService>(
              id: '${logic.downloadService.galleryDownloadSuccessId}::${gallery.gid}',
              builder: (_) => GetBuilder<GalleryDownloadService>(
                id: '${logic.downloadService.downloadImageUrlId}::${gallery.gid}::0',
                builder: (_) {
                  GalleryImage? image = logic.downloadService.galleryDownloadInfos[gallery.gid]?.coverImage;

                  if (image == null) {
                    return Center(
                      child: LoadingAnimationWidget.horizontalRotatingDots(color: UIConfig.downloadPageLoadingIndicatorColor(context), size: 16),
                    );
                  }

                  Widget cover = buildGroupInnerImage(image);

                  if (logic.downloadService.galleryDownloadInfos[gallery.gid]?.downloadProgress.downloadStatus == DownloadStatus.downloaded) {
                    return cover;
                  }

                  return ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Blur(
                      blur: 1,
                      blurColor: UIConfig.downloadPageGridCoverBlurColor,
                      colorOpacity: 0.6,
                      child: cover,
                      overlay: const Icon(CupertinoIcons.arrow_down_circle_fill, size: 20, color: UIConfig.downloadPageGridCoverOverlayColor),
                    ),
                  );
                },
              ),
            ),
          )
          .toList(),
      onTap: inEditMode ? null : () => logic.enterGroup(groupName),
      onLongPress: inEditMode ? null : (_) => logic.handleLongPressGroup(groupName),
      onSecondTap: inEditMode ? null : (_) => logic.handleLongPressGroup(groupName),
    );
  }

  @override
  Widget galleryBuilder(BuildContext context, GalleryDownloadInfo gallery, bool inEditMode) {
    return GetBuilder<GalleryGridDownloadPageLogic>(
      id: '${logic.itemCardId}::${gallery.gid}',
      builder: (_) {
        final bool selected = state.selectedGids.contains(gallery.gid);
        return GridGallery(
          title: gallery.title,
          selected: selected,
          widget: GetBuilder<GalleryDownloadService>(
            id: '${logic.downloadService.galleryDownloadSuccessId}::${gallery.gid}',
            builder: (_) {
              if (logic.downloadService.galleryDownloadInfos[gallery.gid]?.downloadProgress.downloadStatus == DownloadStatus.downloaded) {
                if (selected) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildCover(context, gallery),
                      Positioned(top: 6, left: 6, child: buildDownloadSelectedBadge(context)),
                    ],
                  );
                } else {
                  return _buildCover(context, gallery);
                }
              }

              GalleryDownloadProgress downloadProgress = logic.downloadService.galleryDownloadInfos[gallery.gid]!.downloadProgress;
              GalleryDownloadSpeedComputer speedComputer = logic.downloadService.galleryDownloadInfos[gallery.gid]!.speedComputer;

              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
                    child: Blur(
                      blur: 1.5,
                      blurColor: UIConfig.downloadPageGridCoverBlurColor,
                      colorOpacity: 0.6,
                      child: _buildCover(context, gallery),
                    ),
                  ),
                  _buildCircularProgressIndicator(gallery, downloadProgress),
                  _buildDownloadProgress(gallery, downloadProgress),
                  _buildActionButton(gallery, downloadProgress, speedComputer),
                  if (selected) Positioned(top: 6, left: 6, child: buildDownloadSelectedBadge(context)),
                ],
              );
            },
          ),
          parseFromBot: false,
          isOriginal: gallery.downloadOriginalImage,
          gid: gallery.gid,
          superResolutionType: SuperResolutionType.gallery,
          onTapWidget: inEditMode ? null : () => logic.handleTapItem(gallery),
          onTapTitle: inEditMode ? null : () => logic.handleTapTitle(gallery),
          onLongPress: inEditMode ? null : (position) => logic.handleLongPressOrSecondaryTapItem(gallery, context, position: position),
          onSecondTap: inEditMode ? null : (position) => logic.handleLongPressOrSecondaryTapItem(gallery, context, position: position),
          onTertiaryTap: inEditMode ? null : () => logic.handleTapTitle(gallery),
        );
      },
    );
  }

  GetBuilder<GalleryDownloadService> _buildCover(BuildContext context, GalleryDownloadInfo gallery) {
    return GetBuilder<GalleryDownloadService>(
      id: '${logic.downloadService.downloadImageUrlId}::${gallery.gid}::0',
      builder: (_) {
        GalleryImage? image = logic.downloadService.galleryDownloadInfos[gallery.gid]?.coverImage;

        if (image?.downloadStatus == DownloadStatus.downloaded) {
          return buildGalleryImage(image!);
        }

        return Container(
          decoration: BoxDecoration(
            color: IOS27Palette.fill(context).withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
          ),
        );
      },
    );
  }

  Center _buildCircularProgressIndicator(GalleryDownloadInfo gallery, GalleryDownloadProgress downloadProgress) {
    return Center(
      child: GetBuilder<GalleryDownloadService>(
        id: '${logic.downloadService.galleryDownloadProgressId}::${gallery.gid}',
        builder: (_) {
          final double progress = downloadProgress.totalCount > 0
              ? (downloadProgress.curCount / downloadProgress.totalCount).clamp(0.0, 1.0)
              : 0.0;
          return ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: UIConfig.downloadPageGridViewCircularProgressSize,
              minHeight: UIConfig.downloadPageGridViewCircularProgressSize,
            ),
            child: CircularProgressIndicator(
              strokeWidth: 3,
              value: progress,
              color: UIConfig.downloadPageGridProgressColor,
              backgroundColor: UIConfig.downloadPageGridProgressBackGroundColor,
            ),
          );
        },
      ),
    );
  }

  Center _buildDownloadProgress(GalleryDownloadInfo gallery, GalleryDownloadProgress downloadProgress) {
    return Center(
      child: GetBuilder<GalleryDownloadService>(
        id: '${logic.downloadService.galleryDownloadProgressId}::${gallery.gid}',
        builder: (_) => Text(
          '${downloadProgress.curCount} / ${downloadProgress.totalCount}',
          style: const TextStyle(
            fontSize: UIConfig.downloadPageGridViewInfoTextSize,
            color: UIConfig.downloadPageGridTextColor,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ).marginOnly(top: 60),
    );
  }

  GestureDetector _buildActionButton(GalleryDownloadInfo gallery, GalleryDownloadProgress downloadProgress, GalleryDownloadSpeedComputer speedComputer) {
    return GestureDetector(
      onTap: () {
        downloadProgress.downloadStatus == DownloadStatus.paused
            ? logic.downloadService.resumeDownloadGallery(gallery)
            : logic.downloadService.pauseDownloadGallery(gallery);
      },
      child: Center(
        child: GetBuilder<GalleryDownloadService>(
          id: '${logic.downloadService.galleryDownloadProgressId}::${gallery.gid}',
          builder: (_) => downloadProgress.downloadStatus == DownloadStatus.downloading
              ? GetBuilder<GalleryDownloadService>(
                  id: '${logic.downloadService.galleryDownloadSpeedComputerId}::${gallery.gid}',
                  builder: (_) => Text(
                    speedComputer.speed,
                    style: const TextStyle(
                      fontSize: UIConfig.downloadPageGridViewSpeedTextSize,
                      color: UIConfig.downloadPageGridTextColor,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              : Icon(
                  downloadProgress.downloadStatus == DownloadStatus.paused ? CupertinoIcons.play_fill : CupertinoIcons.checkmark_alt,
                  size: 18,
                  color: UIConfig.downloadPageGridTextColor,
                ),
        ),
      ),
    );
  }
}

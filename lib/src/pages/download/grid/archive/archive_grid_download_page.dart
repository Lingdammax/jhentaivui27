import 'dart:math';

import 'package:blur/blur.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/database/database.dart';
import 'package:jhentai/src/mixin/scroll_to_top_page_mixin.dart';
import 'package:jhentai/src/pages/download/download_base_page.dart';
import 'package:jhentai/src/pages/download/mixin/archive/archive_download_page_logic_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/archive/archive_download_page_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/archive/archive_download_page_state_mixin.dart';
import 'package:jhentai/src/service/super_resolution_service.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../../model/gallery_image.dart';
import '../../../../routes/routes.dart';
import '../../../../service/archive_download_service.dart';
import '../../../../utils/byte_util.dart';
import '../../../../utils/route_util.dart';
import '../../mixin/basic/multi_select/multi_select_download_page_mixin.dart';
import '../mixin/grid_download_page_mixin.dart';
import 'archive_grid_download_page_logic.dart';
import 'archive_grid_download_page_state.dart';

class ArchiveGridDownloadPage extends StatelessWidget with Scroll2TopPageMixin, MultiSelectDownloadPageMixin, ArchiveDownloadPageMixin, GridBasePage {
  ArchiveGridDownloadPage({Key? key}) : super(key: key);

  @override
  final DownloadPageGalleryType galleryType = DownloadPageGalleryType.archive;
  @override
  final ArchiveGridDownloadPageLogic logic = Get.put<ArchiveGridDownloadPageLogic>(ArchiveGridDownloadPageLogic(), permanent: true);
  @override
  final ArchiveGridDownloadPageState state = Get.find<ArchiveGridDownloadPageLogic>().state;

  @override
  ArchiveDownloadPageLogicMixin get archiveDownloadPageLogic => logic;

  @override
  ArchiveDownloadPageStateMixin get archiveDownloadPageState => state;

  @override
  List<Widget> buildAppBarActions(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    return [
      GetBuilder<ArchiveGridDownloadPageLogic>(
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
    List<ArchiveDownloadedData> archives = state.galleryObjectsWithGroup(groupName);

    return GridGroup(
      groupName: groupName,
      contentSize: archives.length,
      widgets: archives
          .sublist(0, min(GridGroup.maxWidgetCount, archives.length))
          .map(
            (archive) => GetBuilder<ArchiveDownloadService>(
              id: '${ArchiveDownloadService.archiveStatusId}::${archive.gid}',
              builder: (_) {
                Widget cover = buildGroupInnerImage(GalleryImage(url: archive.coverUrl));

                if (archiveDownloadService.archiveDownloadInfos[archive.gid]?.archiveStatus == ArchiveStatus.completed) {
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
          )
          .toList(),
      onTap: inEditMode ? null : () => logic.enterGroup(groupName),
      onLongPress: inEditMode ? null : (_) => logic.handleLongPressGroup(groupName),
      onSecondTap: inEditMode ? null : (_) => logic.handleLongPressGroup(groupName),
    );
  }

  @override
  Widget galleryBuilder(BuildContext context, ArchiveDownloadedData archive, bool inEditMode) {
    return GetBuilder<ArchiveGridDownloadPageLogic>(
      id: '${logic.itemCardId}::${archive.gid}',
      builder: (_) {
        final bool selected = state.selectedGids.contains(archive.gid);
        ArchiveDownloadInfo archiveDownloadInfo = archiveDownloadService.archiveDownloadInfos[archive.gid]!;

        return GridGallery(
          title: archive.title,
          selected: selected,
          widget: GetBuilder<ArchiveDownloadService>(
            id: '${ArchiveDownloadService.archiveStatusId}::${archive.gid}',
            builder: (_) {
              Widget cover = buildGalleryImage(GalleryImage(url: archive.coverUrl));

              if (archiveDownloadService.archiveDownloadInfos[archive.gid]?.archiveStatus == ArchiveStatus.completed) {
                if (selected) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      cover,
                      Positioned(top: 6, left: 6, child: buildDownloadSelectedBadge(context)),
                    ],
                  );
                } else {
                  return cover;
                }
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
                    child: Blur(
                      blur: 1.5,
                      blurColor: UIConfig.downloadPageGridCoverBlurColor,
                      colorOpacity: 0.6,
                      child: cover,
                    ),
                  ),
                  _buildCircularProgressIndicator(archive, archiveDownloadInfo),
                  _buildDownloadProgress(archive, archiveDownloadInfo),
                  _buildActionButton(archiveDownloadInfo, archive),
                  if (selected) Positioned(top: 6, left: 6, child: buildDownloadSelectedBadge(context)),
                ],
              );
            },
          ),
          parseFromBot: archiveDownloadService.archiveDownloadInfos[archive.gid]?.parseSource == ArchiveParseSource.bot.code,
          isOriginal: archive.isOriginal,
          gid: archive.gid,
          superResolutionType: SuperResolutionType.archive,
          onTapWidget: inEditMode ? null : () => logic.handleTapItem(archive),
          onTapTitle: inEditMode ? null : () => logic.handleTapTitle(archive),
          onLongPress: inEditMode ? null : (position) => logic.handleLongPressOrSecondaryTapItem(archive, context, position: position),
          onSecondTap: inEditMode ? null : (position) => logic.handleLongPressOrSecondaryTapItem(archive, context, position: position),
          onTertiaryTap: inEditMode ? null : () => logic.handleTapTitle(archive),
        );
      },
    );
  }

  Center _buildCircularProgressIndicator(ArchiveDownloadedData archive, ArchiveDownloadInfo archiveDownloadInfo) {
    return Center(
      child: GetBuilder<ArchiveDownloadService>(
        id: '${ArchiveDownloadService.archiveSpeedComputerId}::${archive.gid}::${archive.isOriginal}',
        builder: (_) {
          final double progress = archiveDownloadInfo.size > 0
              ? (archiveDownloadInfo.speedComputer.downloadedBytes / archiveDownloadInfo.size).clamp(0.0, 1.0)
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

  Center _buildDownloadProgress(ArchiveDownloadedData archive, ArchiveDownloadInfo archiveDownloadInfo) {
    return Center(
      child: GetBuilder<ArchiveDownloadService>(
        id: '${ArchiveDownloadService.archiveSpeedComputerId}::${archive.gid}::${archive.isOriginal}',
        builder: (_) => Text(
          '${byte2String(archiveDownloadInfo.speedComputer.downloadedBytes.toDouble())} / ${byte2String(archiveDownloadInfo.size.toDouble())}',
          style: const TextStyle(
            fontSize: UIConfig.downloadPageGridViewInfoTextSize,
            color: UIConfig.downloadPageGridTextColor,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ).marginOnly(top: 60),
    );
  }

  GestureDetector _buildActionButton(ArchiveDownloadInfo archiveDownloadInfo, ArchiveDownloadedData archive) {
    return GestureDetector(
      onTap: () => archiveDownloadInfo.archiveStatus == ArchiveStatus.needReUnlock
          ? logic.handleReUnlockArchive(archive)
          : archiveDownloadInfo.archiveStatus == ArchiveStatus.paused
              ? archiveDownloadService.resumeDownloadArchive(archive.gid)
              : archiveDownloadService.pauseDownloadArchive(archive.gid),
      child: Center(
        child: GetBuilder<ArchiveDownloadService>(
          id: '${ArchiveDownloadService.archiveStatusId}::${archive.gid}',
          builder: (_) =>
              archiveDownloadInfo.archiveStatus.code >= ArchiveStatus.unlocking.code && archiveDownloadInfo.archiveStatus.code <= ArchiveStatus.downloading.code
                  ? GetBuilder<ArchiveDownloadService>(
                      id: '${ArchiveDownloadService.archiveSpeedComputerId}::${archive.gid}::${archive.isOriginal}',
                      builder: (_) => Text(
                        archiveDownloadInfo.speedComputer.speed,
                        style: const TextStyle(
                          fontSize: UIConfig.downloadPageGridViewSpeedTextSize,
                          color: UIConfig.downloadPageGridTextColor,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    )
                  : Icon(
                      archiveDownloadInfo.archiveStatus == ArchiveStatus.needReUnlock
                          ? CupertinoIcons.lock_open_fill
                          : archiveDownloadInfo.archiveStatus == ArchiveStatus.paused
                              ? CupertinoIcons.play_fill
                              : archiveDownloadInfo.archiveStatus == ArchiveStatus.completed
                                  ? CupertinoIcons.checkmark_alt
                                  : CupertinoIcons.doc_fill,
                      size: 18,
                      color: UIConfig.downloadPageGridTextColor,
                    ),
        ),
      ),
    );
  }
}

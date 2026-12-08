import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/model/gallery_url.dart';
import 'package:jhentai/src/pages/download/mixin/gallery/gallery_download_page_mixin.dart';
import 'package:jhentai/src/service/super_resolution_service.dart' as srs;
import 'package:jhentai/src/setting/preference_setting.dart';
import 'package:jhentai/src/widget/grouped_list.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import '../../../../mixin/scroll_to_top_page_mixin.dart';
import '../../../../model/gallery_image.dart';
import '../../../../routes/routes.dart';
import '../../../../service/gallery_download/gallery_download_service.dart';
import '../../../../service/super_resolution_service.dart';
import '../../../../setting/performance_setting.dart';
import '../../../../utils/date_util.dart';
import '../../../../utils/route_util.dart';
import '../../../../widget/eh_gallery_category_tag.dart';
import '../../../../widget/eh_image.dart';
import '../../../details/details_page_logic.dart';
import '../../download_base_page.dart';
import '../../mixin/basic/multi_select/multi_select_download_page_logic_mixin.dart';
import '../../mixin/basic/multi_select/multi_select_download_page_mixin.dart';
import '../../mixin/basic/multi_select/multi_select_download_page_state_mixin.dart';
import '../../mixin/gallery/gallery_download_page_logic_mixin.dart';
import '../../mixin/gallery/gallery_download_page_state_mixin.dart';
import 'gallery_list_download_page_logic.dart';
import 'gallery_list_download_page_state.dart';

class GalleryListDownloadPage extends StatelessWidget with Scroll2TopPageMixin, MultiSelectDownloadPageMixin, GalleryDownloadPageMixin {
  GalleryListDownloadPage({Key? key}) : super(key: key);

  final GalleryListDownloadPageLogic logic = Get.put<GalleryListDownloadPageLogic>(GalleryListDownloadPageLogic(), permanent: true);
  final GalleryListDownloadPageState state = Get.find<GalleryListDownloadPageLogic>().state;

  @override
  MultiSelectDownloadPageLogicMixin get multiSelectDownloadPageLogic => logic;

  @override
  MultiSelectDownloadPageStateMixin get multiSelectDownloadPageState => state;

  @override
  GalleryDownloadPageLogicMixin get galleryDownloadPageLogic => logic;

  @override
  GalleryDownloadPageStateMixin get galleryDownloadPageState => state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: buildAppBar(context),
      body: buildBody(context),
      floatingActionButton: buildFloatingActionButton(),
      bottomNavigationBar: buildBottomAppBar(),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return buildDownloadGlassAppBar(
      context,
      leading: buildDownloadLeadingButton(context),
      title: const DownloadPageSegmentControl(galleryType: DownloadPageGalleryType.download),
      actions: [
        buildDownloadGlassPopupMenu<int>(
          context,
          itemBuilder: (context) {
            return [
              buildDownloadPopupMenuItem(context, value: 0, icon: CupertinoIcons.square_grid_2x2, label: 'switch2GridMode'.tr),
              buildDownloadPopupMenuItem(context, value: 1, icon: CupertinoIcons.checkmark_alt_circle, label: 'multiSelect'.tr),
              buildDownloadPopupMenuItem(context, value: 2, icon: CupertinoIcons.play_fill, label: 'resumeAllTasks'.tr),
              buildDownloadPopupMenuItem(context, value: 3, icon: CupertinoIcons.pause_fill, label: 'pauseAllTasks'.tr),
              buildDownloadPopupMenuItem(context, value: 4, icon: CupertinoIcons.search, label: 'search'.tr),
            ];
          },
          onSelected: (value) {
            if (value == 0) {
              DownloadPageBodyTypeChangeNotification(bodyType: DownloadPageBodyType.grid).dispatch(context);
            }
            if (value == 1) {
              logic.enterSelectMode();
            }
            if (value == 2) {
              logic.downloadService.resumeAllDownloadGallery();
            }
            if (value == 3) {
              logic.downloadService.pauseAllDownloadGallery();
            }
            if (value == 4) {
              toRoute(Routes.downloadSearch);
            }
          },
        ),
      ],
    );
  }

  Widget buildBody(BuildContext context) {
    return GetBuilder<GalleryDownloadService>(
      id: logic.downloadService.galleryCountChangedId,
      builder: (_) => GetBuilder<GalleryListDownloadPageLogic>(
        id: logic.bodyId,
        builder: (_) => NotificationListener<UserScrollNotification>(
          onNotification: logic.onUserScroll,
          child: FutureBuilder(
            future: state.displayGroupsCompleter.future,
            builder: (_, __) {
              if (!state.displayGroupsCompleter.isCompleted) {
                return const Center();
              }

              final List<String> allGroups = logic.downloadService.allGroups;
              final String? firstGroup = allGroups.isNotEmpty ? allGroups.first : null;
              final String? lastGroup = allGroups.isNotEmpty ? allGroups.last : null;

              return GroupedList<String, GalleryDownloadInfo>(
                maxGalleryNum4Animation: performanceSetting.maxGalleryNum4Animation.value,
                scrollController: state.scrollController,
                controller: state.groupedListController,
                groups: Map.fromEntries(allGroups.map((e) => MapEntry(e, state.displayGroups.contains(e)))),
                elements: logic.downloadService.galleries,
                elementGroup: (GalleryDownloadInfo gallery) => gallery.group,
                groupBuilder: (context, groupName, isOpen) {
                  final bool isFirst = groupName == firstGroup;
                  final bool isLast = groupName == lastGroup;
                  final List<GalleryDownloadInfo> groupGalleries = logic.downloadService.galleriesWithGroup(groupName);
                  final bool addBottomSpace = isLast && (!isOpen || groupGalleries.isEmpty);
                  return Padding(
                    padding: EdgeInsets.only(
                      left: 14,
                      right: 14,
                      top: isFirst ? MediaQuery.paddingOf(context).top + 10 : 6,
                      bottom: addBottomSpace ? 108 : 5,
                    ),
                    child: _groupBuilder(context, groupName, isOpen, groupGalleries.length),
                  );
                },
                elementBuilder: (BuildContext context, String group, GalleryDownloadInfo gallery, isOpen) {
                  final List<GalleryDownloadInfo> lastGroupGalleries =
                      group == lastGroup ? logic.downloadService.galleriesWithGroup(group) : const [];
                  final bool isLastElement =
                      group == lastGroup && lastGroupGalleries.isNotEmpty && lastGroupGalleries.last.gid == gallery.gid;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isLastElement ? 108 : 0),
                    child: _itemBuilder(context, gallery),
                  );
                },
                groupUniqueKey: (String group) => group,
                elementUniqueKey: (GalleryDownloadInfo gallery) => gallery.gid.toString(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _groupBuilder(BuildContext context, String groupName, bool isOpen, int count) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => logic.toggleDisplayGroups(groupName),
      onLongPress: () => logic.handleLongPressGroup(groupName),
      onSecondaryTap: () => logic.handleLongPressGroup(groupName),
      child: buildDownloadGroupCapsule(
        context,
        icon: CupertinoIcons.folder_fill,
        title: groupName,
        count: count,
        trailing: GroupOpenIndicator(isOpen: isOpen),
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, GalleryDownloadInfo gallery) {
    return Slidable(
      key: Key(gallery.gid.toString()),
      endActionPane: _buildEndActionPane(context, gallery),
      child: GestureDetector(
        onSecondaryTapDown: (details) => logic.handleLongPressOrSecondaryTapItem(gallery, context, position: details.globalPosition),
        onLongPressStart: (details) => logic.handleLongPressOrSecondaryTapItem(gallery, context, position: details.globalPosition),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _buildCard(context, gallery),
        ),
      ),
    );
  }

  ActionPane _buildEndActionPane(BuildContext context, GalleryDownloadInfo gallery) {
    final Color surface = IOS27Palette.cardSurface(context);
    return ActionPane(
      motion: const DrawerMotion(),
      extentRatio: 0.42,
      children: [
        SlidableAction(
          icon: CupertinoIcons.folder,
          foregroundColor: Theme.of(context).colorScheme.primary,
          backgroundColor: surface,
          borderRadius: BorderRadius.circular(16),
          onPressed: (_) => logic.handleChangeGroup(gallery),
        ),
        SlidableAction(
          icon: CupertinoIcons.arrow_up_arrow_down,
          foregroundColor: IOS27Palette.appleOrange,
          backgroundColor: surface,
          borderRadius: BorderRadius.circular(16),
          onPressed: (BuildContext context) => logic.showPrioritySheet(gallery, context),
        ),
        SlidableAction(
          icon: CupertinoIcons.trash,
          foregroundColor: IOS27Palette.appleRed(context),
          backgroundColor: surface,
          borderRadius: BorderRadius.circular(16),
          onPressed: (BuildContext context) => logic.handleRemoveItem(gallery, true, context),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, GalleryDownloadInfo gallery) {
    return GetBuilder<GalleryListDownloadPageLogic>(
      id: '${logic.itemCardId}::${gallery.gid}',
      builder: (_) {
        final bool selected = state.selectedGids.contains(gallery.gid);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: UIConfig.downloadPageCardHeight + 8,
          decoration: buildDownloadCardDecoration(context, selected: selected),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
            child: Row(
              children: [
                _buildCover(context, gallery, selected),
                _buildInfo(context, gallery),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCover(BuildContext context, GalleryDownloadInfo gallery, bool selected) {
    const double coverWidth = UIConfig.downloadPageCoverWidth - 10;
    const double coverHeight = UIConfig.downloadPageCardHeight - 4;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => toRoute(
          Routes.details,
          arguments: DetailsPageArgument(galleryUrl: GalleryUrl.parse(gallery.galleryUrl)),
        ),
        child: Stack(
          children: [
            GetBuilder<GalleryDownloadService>(
              id: '${logic.downloadService.downloadImageUrlId}::${gallery.gid}::0',
              builder: (_) {
                GalleryImage? image = logic.downloadService.galleryDownloadInfos[gallery.gid]?.coverImage;

                /// cover is the first image, if we haven't downloaded first image, then return a [UIConfig.loadingAnimation]
                if (image?.downloadStatus != DownloadStatus.downloaded) {
                  return Container(
                    width: coverWidth,
                    height: coverHeight,
                    decoration: BoxDecoration(
                      color: IOS27Palette.fill(context).withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
                    ),
                    child: Center(child: UIConfig.loadingAnimation(context)),
                  );
                }

                return EHImage(
                  galleryImage: image!,
                  containerWidth: coverWidth,
                  containerHeight: coverHeight,
                  borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
                  fit: BoxFit.cover,
                  maxBytes: 2 * 1024 * 1024,
                );
              },
            ),
            if (selected)
              Positioned(
                top: 6,
                left: 6,
                child: buildDownloadSelectedBadge(context),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfo(BuildContext context, GalleryDownloadInfo gallery) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => logic.handleTapItem(gallery),
        child: Padding(
          padding: const EdgeInsets.only(left: 4, right: 12, bottom: 8, top: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInfoHeader(context, gallery),
              const Expanded(child: SizedBox()),
              _buildInfoCenter(context, gallery),
              const Expanded(child: SizedBox()),
              _buildInfoFooter(context, gallery),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoHeader(BuildContext context, GalleryDownloadInfo gallery) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          gallery.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: UIConfig.downloadPageCardTitleSize,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.25,
            height: 1.22,
            color: IOS27Palette.label(context),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (gallery.uploader != null)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    gallery.uploader!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: UIConfig.downloadPageCardTextSize, color: IOS27Palette.secondaryLabel(context)),
                  ),
                ),
              ),
            Text(
              preferenceSetting.showUtcTime.isTrue ? gallery.publishTime : DateUtil.transformUtc2LocalTimeString(gallery.publishTime),
              style: TextStyle(
                fontSize: UIConfig.downloadPageCardTextSize,
                color: IOS27Palette.secondaryLabel(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ).marginOnly(top: 4),
      ],
    );
  }

  Widget _buildInfoCenter(BuildContext context, GalleryDownloadInfo gallery) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EHGalleryCategoryTag(category: gallery.category),
        const Expanded(child: SizedBox()),
        _buildIsOriginal(context, gallery),
        _buildSuperResolutionLabel(context, gallery),
        _buildPriority(context, gallery),
        _buildButton(context, gallery),
      ],
    );
  }

  Widget _buildIsOriginal(BuildContext context, GalleryDownloadInfo gallery) {
    bool isOriginal = gallery.downloadOriginalImage;
    if (!isOriginal) {
      return const SizedBox();
    }

    return buildDownloadMicroBadge(
      context,
      label: 'original'.tr,
      margin: const EdgeInsets.only(right: 6),
    );
  }

  Widget _buildSuperResolutionLabel(BuildContext context, GalleryDownloadInfo gallery) {
    return GetBuilder<srs.SuperResolutionService>(
      id: '${srs.SuperResolutionService.superResolutionId}::${gallery.gid}',
      builder: (_) {
        srs.SuperResolutionInfo? superResolutionInfo = superResolutionService.get(gallery.gid, srs.SuperResolutionType.gallery);

        if (superResolutionInfo == null) {
          return const SizedBox();
        }

        final String text = superResolutionInfo.status == srs.SuperResolutionStatus.paused
            ? 'AI'
            : superResolutionInfo.status == srs.SuperResolutionStatus.success
                ? 'AI'
                : 'AI(${superResolutionInfo.imageStatuses.fold<int>(0, (previousValue, element) => previousValue + (element == srs.SuperResolutionStatus.success ? 1 : 0))}/${superResolutionInfo.imageStatuses.length})';

        return buildDownloadMicroBadge(
          context,
          label: text,
          color: IOS27Palette.applePurple,
          strikeThrough: superResolutionInfo.status == srs.SuperResolutionStatus.paused,
          margin: const EdgeInsets.only(right: 6),
        );
      },
    );
  }

  Widget _buildPriority(BuildContext context, GalleryDownloadInfo gallery) {
    int? priority = logic.downloadService.galleryDownloadInfos[gallery.gid]?.priority;
    if (priority == null || priority == GalleryDownloadService.defaultDownloadGalleryPriority) {
      return const SizedBox();
    }

    final String? label = switch (priority) {
      1 => 'P1',
      2 => 'P2',
      3 => 'P3',
      5 => 'P5',
      _ => null,
    };
    if (label == null) {
      return const SizedBox();
    }

    return buildDownloadMicroBadge(
      context,
      label: label,
      color: IOS27Palette.appleOrange,
      margin: const EdgeInsets.only(right: 6),
    );
  }

  Widget _buildButton(BuildContext context, GalleryDownloadInfo gallery) {
    return GetBuilder<GalleryDownloadService>(
      id: '${logic.downloadService.galleryDownloadProgressId}::${gallery.gid}',
      builder: (_) {
        final bool isDark = IOS27Palette.isDark(context);
        final DownloadStatus downloadStatus = logic.downloadService.galleryDownloadInfos[gallery.gid]!.downloadProgress.downloadStatus;
        final bool isDone = downloadStatus == DownloadStatus.downloaded;
        final Color tint = isDone ? IOS27Palette.appleGreen(context) : Theme.of(context).colorScheme.primary;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            downloadStatus == DownloadStatus.paused
                ? logic.downloadService.resumeDownloadGallery(gallery)
                : logic.downloadService.pauseDownloadGallery(gallery);
          },
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: isDark ? 0.22 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              downloadStatus == DownloadStatus.paused
                  ? CupertinoIcons.play_fill
                  : downloadStatus == DownloadStatus.downloading
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.checkmark_alt,
              size: 14,
              color: tint,
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoFooter(BuildContext context, GalleryDownloadInfo gallery) {
    return GetBuilder<GalleryDownloadService>(
      id: '${logic.downloadService.galleryDownloadProgressId}::${gallery.gid}',
      builder: (_) {
        GalleryDownloadProgress downloadProgress = logic.downloadService.galleryDownloadInfos[gallery.gid]!.downloadProgress;
        GalleryDownloadSpeedComputer speedComputer = logic.downloadService.galleryDownloadInfos[gallery.gid]!.speedComputer;
        final double progress = downloadProgress.totalCount > 0
            ? (downloadProgress.curCount / downloadProgress.totalCount).clamp(0.0, 1.0)
            : 0.0;
        return Column(
          children: [
            Row(
              children: [
                if (downloadProgress.downloadStatus == DownloadStatus.downloading)
                  GetBuilder<GalleryDownloadService>(
                    id: '${logic.downloadService.galleryDownloadSpeedComputerId}::${gallery.gid}',
                    builder: (_) => Text(
                      speedComputer.speed,
                      style: TextStyle(
                        fontSize: UIConfig.downloadPageCardTextSize,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                const Expanded(child: SizedBox()),
                Text(
                  '${downloadProgress.curCount}/${downloadProgress.totalCount}',
                  style: TextStyle(
                    fontSize: UIConfig.downloadPageCardTextSize,
                    color: IOS27Palette.secondaryLabel(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            if (downloadProgress.downloadStatus != DownloadStatus.downloaded)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 3.5,
                    value: progress,
                    backgroundColor: IOS27Palette.fill(context),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      downloadProgress.downloadStatus == DownloadStatus.paused
                          ? IOS27Palette.tertiaryLabel(context)
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

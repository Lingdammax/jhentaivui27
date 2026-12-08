import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/database/database.dart';
import 'package:jhentai/src/mixin/scroll_to_top_page_mixin.dart';
import 'package:jhentai/src/model/gallery_url.dart';
import 'package:jhentai/src/pages/download/mixin/archive/archive_download_page_logic_mixin.dart';
import 'package:jhentai/src/pages/download/mixin/archive/archive_download_page_state_mixin.dart';
import 'package:jhentai/src/widget/grouped_list.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';

import '../../../../model/gallery_image.dart';
import '../../../../routes/routes.dart';
import '../../../../service/archive_download_service.dart';
import '../../../../service/super_resolution_service.dart' as srs;
import '../../../../service/super_resolution_service.dart';
import '../../../../setting/performance_setting.dart';
import '../../../../setting/preference_setting.dart';
import '../../../../utils/byte_util.dart';
import '../../../../utils/date_util.dart';
import '../../../../utils/route_util.dart';
import '../../../../widget/eh_gallery_category_tag.dart';
import '../../../../widget/eh_image.dart';
import '../../../details/details_page_logic.dart';
import '../../download_base_page.dart';
import '../../mixin/archive/archive_download_page_mixin.dart';
import '../../mixin/basic/multi_select/multi_select_download_page_mixin.dart';
import 'archive_list_download_page_logic.dart';
import 'archive_list_download_page_state.dart';

class ArchiveListDownloadPage extends StatelessWidget with Scroll2TopPageMixin, MultiSelectDownloadPageMixin, ArchiveDownloadPageMixin {
  ArchiveListDownloadPage({Key? key}) : super(key: key);

  final ArchiveListDownloadPageLogic logic = Get.put<ArchiveListDownloadPageLogic>(ArchiveListDownloadPageLogic(), permanent: true);
  final ArchiveListDownloadPageState state = Get.find<ArchiveListDownloadPageLogic>().state;

  @override
  ArchiveDownloadPageLogicMixin get archiveDownloadPageLogic => logic;

  @override
  ArchiveDownloadPageStateMixin get archiveDownloadPageState => state;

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
      title: const DownloadPageSegmentControl(galleryType: DownloadPageGalleryType.archive),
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
              archiveDownloadService.resumeAllDownloadArchive();
            }
            if (value == 3) {
              archiveDownloadService.pauseAllDownloadArchive();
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
    return GetBuilder<ArchiveDownloadService>(
      id: archiveDownloadService.galleryCountChangedId,
      builder: (_) => GetBuilder<ArchiveListDownloadPageLogic>(
        id: logic.bodyId,
        builder: (_) => NotificationListener<UserScrollNotification>(
          onNotification: logic.onUserScroll,
          child: FutureBuilder(
            future: state.displayGroupsCompleter.future,
            builder: (_, __) {
              if (!state.displayGroupsCompleter.isCompleted) {
                return const Center();
              }

              final List<String> allGroups = archiveDownloadService.allGroups;
              final String? firstGroup = allGroups.isNotEmpty ? allGroups.first : null;
              final String? lastGroup = allGroups.isNotEmpty ? allGroups.last : null;

              return GroupedList<String, ArchiveDownloadedData>(
                maxGalleryNum4Animation: performanceSetting.maxGalleryNum4Animation.value,
                scrollController: state.scrollController,
                controller: state.groupedListController,
                groups: Map.fromEntries(allGroups.map((e) => MapEntry(e, state.displayGroups.contains(e)))),
                elements: archiveDownloadService.archives,
                elementGroup: (ArchiveDownloadedData archive) => archiveDownloadService.archiveDownloadInfos[archive.gid]!.group,
                groupBuilder: (context, groupName, isOpen) {
                  final bool isFirst = groupName == firstGroup;
                  final bool isLast = groupName == lastGroup;
                  final List<ArchiveDownloadedData> groupArchives = archiveDownloadService.archivesWithGroup(groupName);
                  final bool addBottomSpace = isLast && (!isOpen || groupArchives.isEmpty);
                  return Padding(
                    padding: EdgeInsets.only(
                      left: 14,
                      right: 14,
                      top: isFirst ? MediaQuery.paddingOf(context).top + 10 : 6,
                      bottom: addBottomSpace ? 108 : 5,
                    ),
                    child: _groupBuilder(context, groupName, isOpen, groupArchives.length),
                  );
                },
                elementBuilder: (BuildContext context, String group, ArchiveDownloadedData archive, isOpen) {
                  final List<ArchiveDownloadedData> lastGroupArchives =
                      group == lastGroup ? archiveDownloadService.archivesWithGroup(group) : const [];
                  final bool isLastElement =
                      group == lastGroup && lastGroupArchives.isNotEmpty && lastGroupArchives.last.gid == archive.gid;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isLastElement ? 108 : 0),
                    child: _itemBuilder(context, archive),
                  );
                },
                groupUniqueKey: (String group) => group,
                elementUniqueKey: (ArchiveDownloadedData archive) => archive.gid.toString(),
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

  Widget _itemBuilder(BuildContext context, ArchiveDownloadedData archive) {
    return Slidable(
      key: Key(archive.gid.toString()),
      endActionPane: _buildEndActionPane(context, archive),
      child: GestureDetector(
        onSecondaryTapDown: (details) => logic.handleLongPressOrSecondaryTapItem(archive, context, position: details.globalPosition),
        onLongPressStart: (details) => logic.handleLongPressOrSecondaryTapItem(archive, context, position: details.globalPosition),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _buildCard(context, archive),
        ),
      ),
    );
  }

  ActionPane _buildEndActionPane(BuildContext context, ArchiveDownloadedData archive) {
    final Color surface = IOS27Palette.cardSurface(context);
    return ActionPane(
      motion: const DrawerMotion(),
      extentRatio: 0.32,
      children: [
        SlidableAction(
          icon: CupertinoIcons.folder,
          foregroundColor: Theme.of(context).colorScheme.primary,
          backgroundColor: surface,
          borderRadius: BorderRadius.circular(16),
          onPressed: (_) => logic.handleChangeArchiveGroup(archive),
        ),
        SlidableAction(
          icon: CupertinoIcons.trash,
          foregroundColor: IOS27Palette.appleRed(context),
          backgroundColor: surface,
          borderRadius: BorderRadius.circular(16),
          onPressed: (BuildContext context) => logic.handleRemoveItem(archive),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, ArchiveDownloadedData archive) {
    return GetBuilder<ArchiveListDownloadPageLogic>(
      id: '${logic.itemCardId}::${archive.gid}',
      builder: (_) {
        final bool selected = state.selectedGids.contains(archive.gid);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: buildDownloadCardDecoration(context, selected: selected),
          height: UIConfig.downloadPageCardHeight + 8,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
            child: Row(
              children: [
                _buildCover(context, archive, selected),
                _buildInfo(context, archive),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCover(BuildContext context, ArchiveDownloadedData archive, bool selected) {
    const double coverWidth = UIConfig.downloadPageCoverWidth - 10;
    const double coverHeight = UIConfig.downloadPageCardHeight - 4;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => toRoute(
          Routes.details,
          arguments: DetailsPageArgument(galleryUrl: GalleryUrl.parse(archive.galleryUrl)),
        ),
        child: Stack(
          children: [
            EHImage(
              galleryImage: GalleryImage(url: archive.coverUrl),
              containerWidth: coverWidth,
              containerHeight: coverHeight,
              borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
              fit: BoxFit.cover,
              maxBytes: 2 * 1024 * 1024,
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

  Widget _buildInfo(BuildContext context, ArchiveDownloadedData archive) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => logic.handleTapItem(archive),
        child: Padding(
          padding: const EdgeInsets.only(left: 4, right: 12, bottom: 8, top: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInfoHeader(context, archive),
              const Expanded(child: SizedBox()),
              _buildInfoCenter(context, archive),
              const Expanded(child: SizedBox()),
              _buildInfoFooter(context, archive),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoHeader(BuildContext context, ArchiveDownloadedData archive) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          archive.title,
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
            if (archive.uploader != null)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    archive.uploader!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: UIConfig.downloadPageCardTextSize, color: IOS27Palette.secondaryLabel(context)),
                  ),
                ),
              ),
            Text(
              preferenceSetting.showUtcTime.isTrue ? archive.publishTime : DateUtil.transformUtc2LocalTimeString(archive.publishTime),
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

  Widget _buildInfoCenter(BuildContext context, ArchiveDownloadedData archive) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EHGalleryCategoryTag(category: archive.category),
        const Expanded(child: SizedBox()),
        _buildReUnlockButton(context, archive),
        _buildParseFromBot(context, archive),
        _buildIsOriginal(context, archive),
        _buildSuperResolutionLabel(context, archive),
        _buildButton(context, archive),
      ],
    );
  }

  Widget _buildReUnlockButton(BuildContext context, ArchiveDownloadedData archive) {
    ArchiveDownloadInfo archiveDownloadInfo = archiveDownloadService.archiveDownloadInfos[archive.gid]!;

    return GetBuilder<ArchiveDownloadService>(
      id: '${ArchiveDownloadService.archiveStatusId}::${archive.gid}',
      builder: (_) {
        if (archiveDownloadInfo.archiveStatus != ArchiveStatus.needReUnlock) {
          return const SizedBox();
        }

        final bool isDark = IOS27Palette.isDark(context);
        final Color red = IOS27Palette.appleRed(context);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => logic.handleReUnlockArchive(archive),
          child: Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: red.withValues(alpha: isDark ? 0.22 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(CupertinoIcons.lock_open_fill, size: 14, color: red),
          ),
        );
      },
    );
  }

  Widget _buildParseFromBot(BuildContext context, ArchiveDownloadedData archive) {
    ArchiveDownloadInfo archiveDownloadInfo = archiveDownloadService.archiveDownloadInfos[archive.gid]!;
    return GetBuilder<ArchiveListDownloadPageLogic>(
      global: false,
      init: logic,
      id: '${logic.galleryId}::${archive.gid}',
      builder: (_) {
        if (archiveDownloadInfo.parseSource != ArchiveParseSource.bot.code) {
          return const SizedBox();
        }

        return buildDownloadMicroBadge(
          context,
          color: IOS27Palette.appleTeal,
          margin: const EdgeInsets.only(right: 6),
          child: const Icon(
            CupertinoIcons.sparkles,
            size: UIConfig.downloadPageBotIconSize,
            color: IOS27Palette.appleTeal,
          ),
        );
      },
    );
  }

  Widget _buildIsOriginal(BuildContext context, ArchiveDownloadedData archive) {
    bool isOriginal = archive.isOriginal;
    if (!isOriginal) {
      return const SizedBox();
    }

    return buildDownloadMicroBadge(
      context,
      label: 'original'.tr,
      margin: const EdgeInsets.only(right: 6),
    );
  }

  Widget _buildSuperResolutionLabel(BuildContext context, ArchiveDownloadedData archive) {
    return GetBuilder<srs.SuperResolutionService>(
      id: '${srs.SuperResolutionService.superResolutionId}::${archive.gid}',
      builder: (_) {
        srs.SuperResolutionInfo? superResolutionInfo = superResolutionService.get(archive.gid, srs.SuperResolutionType.archive);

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

  Widget _buildButton(BuildContext context, ArchiveDownloadedData archive) {
    ArchiveDownloadInfo archiveDownloadInfo = archiveDownloadService.archiveDownloadInfos[archive.gid]!;

    return GetBuilder<ArchiveDownloadService>(
      id: '${ArchiveDownloadService.archiveStatusId}::${archive.gid}',
      builder: (_) {
        final bool isDark = IOS27Palette.isDark(context);
        final bool isDone = archiveDownloadInfo.archiveStatus == ArchiveStatus.completed;
        final Color tint = isDone ? IOS27Palette.appleGreen(context) : Theme.of(context).colorScheme.primary;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => archiveDownloadInfo.archiveStatus == ArchiveStatus.paused
              ? archiveDownloadService.resumeDownloadArchive(archive.gid)
              : archiveDownloadService.pauseDownloadArchive(archive.gid),
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: isDark ? 0.22 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              archiveDownloadInfo.archiveStatus.code <= ArchiveStatus.paused.code
                  ? CupertinoIcons.play_fill
                  : isDone
                      ? CupertinoIcons.checkmark_alt
                      : CupertinoIcons.pause_fill,
              size: 14,
              color: tint,
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoFooter(BuildContext context, ArchiveDownloadedData archive) {
    ArchiveDownloadInfo archiveDownloadInfo = archiveDownloadService.archiveDownloadInfos[archive.gid]!;

    return GetBuilder<ArchiveDownloadService>(
      id: '${ArchiveDownloadService.archiveStatusId}::${archive.gid}',
      builder: (_) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (archiveDownloadInfo.archiveStatus == ArchiveStatus.downloading)
                  GetBuilder<ArchiveDownloadService>(
                    id: '${ArchiveDownloadService.archiveSpeedComputerId}::${archive.gid}::${archive.isOriginal}',
                    builder: (_) => Text(
                      archiveDownloadInfo.speedComputer.speed,
                      style: TextStyle(
                        fontSize: UIConfig.downloadPageCardTextSize,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                const Expanded(child: SizedBox()),
                if (archiveDownloadInfo.archiveStatus.code <= ArchiveStatus.downloading.code)
                  GetBuilder<ArchiveDownloadService>(
                    id: '${ArchiveDownloadService.archiveSpeedComputerId}::${archive.gid}::${archive.isOriginal}',
                    builder: (_) => Text(
                      '${byte2String(archiveDownloadInfo.speedComputer.downloadedBytes.toDouble())}/${byte2String(archiveDownloadInfo.size.toDouble())}',
                      style: TextStyle(
                        fontSize: UIConfig.downloadPageCardTextSize,
                        color: IOS27Palette.secondaryLabel(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                if (archiveDownloadInfo.archiveStatus != ArchiveStatus.downloading)
                  Text(
                    archiveDownloadInfo.archiveStatus.name.tr,
                    style: TextStyle(fontSize: UIConfig.downloadPageCardTextSize, color: IOS27Palette.secondaryLabel(context), height: 1),
                  ).marginOnly(left: 8),
              ],
            ),
            if (archiveDownloadInfo.archiveStatus.code <= ArchiveStatus.downloading.code)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: GetBuilder<ArchiveDownloadService>(
                    id: '${ArchiveDownloadService.archiveSpeedComputerId}::${archive.gid}::${archive.isOriginal}',
                    builder: (_) {
                      final double progress = archiveDownloadInfo.size > 0
                          ? (archiveDownloadInfo.speedComputer.downloadedBytes / archiveDownloadInfo.size).clamp(0.0, 1.0)
                          : 0.0;
                      return LinearProgressIndicator(
                        minHeight: 3.5,
                        value: progress,
                        backgroundColor: IOS27Palette.fill(context),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          archiveDownloadInfo.archiveStatus.code <= ArchiveStatus.paused.code
                              ? IOS27Palette.tertiaryLabel(context)
                              : Theme.of(context).colorScheme.primary,
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

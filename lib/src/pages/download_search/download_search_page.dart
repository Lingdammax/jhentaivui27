import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/database/database.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/pages/download/download_base_page.dart';
import 'package:jhentai/src/pages/download_search/download_search_state.dart';
import 'package:jhentai/src/service/archive_download_service.dart';
import 'package:jhentai/src/widget/eh_image.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:waterfall_flow/waterfall_flow.dart';

import '../../config/ui_config.dart';
import '../../model/gallery_image.dart';
import '../../model/gallery_url.dart';
import '../../routes/routes.dart';
import '../../service/gallery_download/gallery_download_service.dart';
import '../../service/super_resolution_service.dart';
import '../../utils/byte_util.dart';
import '../../utils/date_util.dart';
import '../../utils/route_util.dart';
import '../../widget/eh_gallery_category_tag.dart';
import '../details/details_page_logic.dart';
import 'download_search_logic.dart';

class DownloadSearchPage extends StatelessWidget {
  DownloadSearchPage({Key? key}) : super(key: key);

  final DownloadSearchLogic logic = Get.put(DownloadSearchLogic());
  final DownloadSearchState state = Get.find<DownloadSearchLogic>().state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('search'.tr)),
      body: Builder(
        builder: (bodyContext) {
          final double topPadding = MediaQuery.paddingOf(bodyContext).top;
          return Stack(
            children: [
              _buildBody(bodyContext, topOffset: topPadding + 64),
              Positioned(
                top: topPadding + 8,
                left: 14,
                right: 14,
                child: _buildSearchField(bodyContext),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return GetBuilder<DownloadSearchLogic>(
      id: logic.searchFieldId,
      builder: (_) => LiquidGlassContainer(
        height: 46,
        borderRadius: 23,
        blurSigma: 22,
        refraction: 12,
        chromatic: 1.4,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            FutureBuilder(
              future: state.searchTypeCompleter.future,
              builder: (_, __) => !state.searchTypeCompleter.isCompleted
                  ? const SizedBox(width: 8)
                  : MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          logic.toggleSearchType();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: isDark ? 0.24 : 0.13),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: accent.withValues(alpha: 0.30), width: 0.5),
                          ),
                          child: Text(
                            state.searchType.desc.tr,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: accent,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: logic.textEditingController,
                textInputAction: TextInputAction.search,
                textAlignVertical: TextAlignVertical.center,
                focusNode: logic.searchFocusNode,
                onTapOutside: (_) => logic.searchFocusNode.unfocus(),
                style: TextStyle(
                  fontSize: 15,
                  color: IOS27Palette.label(context),
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  hintText: 'search'.tr,
                  hintStyle: TextStyle(
                    fontSize: 15,
                    color: IOS27Palette.tertiaryLabel(context),
                  ),
                ),
                onChanged: logic.handleSearchFieldChanged,
              ),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  logic.handleTapClearButton();
                },
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    CupertinoIcons.clear_circled_solid,
                    size: 18,
                    color: IOS27Palette.tertiaryLabel(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, {required double topOffset}) {
    return GetBuilder<DownloadSearchLogic>(
      id: logic.bodyId,
      builder: (_) => EHWheelSpeedController(
        controller: logic.scrollController,
        child: CustomScrollView(
          controller: logic.scrollController,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          scrollBehavior: UIConfig.scrollBehaviourWithScrollBarWithMouse,
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: topOffset)),
            if (state.galleries.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                sliver: SliverList.separated(
                  itemBuilder: (context, index) => _buildGallery(context, state.galleries[index]),
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemCount: state.galleries.length,
                ),
              ),
            if (state.galleries.isNotEmpty && state.archives.isNotEmpty) const SliverToBoxAdapter(child: SizedBox(height: 12)),
            if (state.archives.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                sliver: SliverList.separated(
                  itemBuilder: (context, index) => _buildArchive(context, state.archives[index]),
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemCount: state.archives.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 108)),
          ],
        ),
      ),
    );
  }

  Widget _buildGallery(BuildContext context, GallerySearchVO gallery) {
    return Container(
      height: 168,
      decoration: buildDownloadCardDecoration(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
        child: GetBuilder<GalleryDownloadService>(
          id: '${galleryDownloadService.galleryDownloadProgressId}::${gallery.gid}',
          builder: (_) {
            GalleryDownloadProgress? downloadProgress = galleryDownloadService.galleryDownloadInfos[gallery.gid]?.downloadProgress;
            String? groupName = galleryDownloadService.galleryDownloadInfos[gallery.gid]?.group;

            return Row(
              children: [
                _buildGalleryCover(gallery, context),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => logic.goToGalleryReadPage(gallery),
                    onLongPressStart: (details) => logic.onLongPressGallery(context, gallery, position: details.globalPosition),
                    onSecondaryTapDown: (details) => logic.onLongPressGallery(context, gallery, position: details.globalPosition),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, right: 12, top: 8, bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildGalleryTitle(context, gallery),
                          _buildGalleryUploader(gallery, context),
                          const SizedBox(height: 4),
                          Expanded(child: buildTags(context, gallery.tags)),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              EHGalleryCategoryTag(category: gallery.category),
                              const Expanded(child: SizedBox()),
                              _buildGalleryIsOriginal(context, gallery),
                              _buildGallerySuperResolutionLabel(context, gallery),
                              _buildGalleryPublishTime(gallery, context),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _buildGalleryGroup(groupName, context),
                              const Expanded(child: SizedBox()),
                              _buildGalleryDownloadProgressText(downloadProgress, context),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _buildGalleryDownloadProgressIndicator(downloadProgress, context),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Text _buildGalleryPublishTime(GallerySearchVO gallery, BuildContext context) {
    return Text(
      DateUtil.transformUtc2LocalTimeString(gallery.publishTime),
      style: TextStyle(
        fontSize: UIConfig.galleryCardTextSize,
        color: IOS27Palette.secondaryLabel(context),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  Widget _buildGalleryCover(GallerySearchVO gallery, BuildContext context) {
    const double coverWidth = UIConfig.downloadSearchPageCoverWidth - 10;
    const double coverHeight = 156;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => toRoute(
          Routes.details,
          arguments: DetailsPageArgument(galleryUrl: GalleryUrl.parse(gallery.galleryUrl)),
        ),
        child: GetBuilder<GalleryDownloadService>(
          id: '${galleryDownloadService.downloadImageUrlId}::${gallery.gid}::0',
          builder: (_) {
            GalleryImage? image = galleryDownloadService.galleryDownloadInfos[gallery.gid]?.coverImage;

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
              containerColor: IOS27Palette.cardSurface(context),
              borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
              fit: BoxFit.cover,
              maxBytes: 2 * 1024 * 1024,
            );
          },
        ),
      ),
    );
  }

  Widget _buildGalleryTitle(BuildContext context, GallerySearchVO gallery) {
    return Text(
      gallery.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: UIConfig.galleryCardTitleSize,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 1.2,
        color: IOS27Palette.label(context),
      ),
    );
  }

  Widget _buildGalleryUploader(GallerySearchVO gallery, BuildContext context) {
    if (gallery.uploader == null) {
      return const SizedBox();
    }

    return Text(
      gallery.uploader!,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: UIConfig.galleryCardTextSize, color: IOS27Palette.secondaryLabel(context)),
    );
  }

  Widget buildTags(BuildContext context, List<TagData> tags) {
    final bool isDark = IOS27Palette.isDark(context);
    return Center(
      child: SizedBox(
        height: 44,
        child: WaterfallFlow.builder(
          scrollDirection: Axis.horizontal,
          gridDelegate: const SliverWaterfallFlowDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: tags.length,
          itemBuilder: (_, int index) => Container(
            decoration: BoxDecoration(
              color: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.72 : 0.75),
              borderRadius: BorderRadius.circular(7),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 7),
            alignment: Alignment.center,
            child: Text(
              tags[index].tagName ?? tags[index].key,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              strutStyle: const StrutStyle(fontSize: 11, height: 1.15, forceStrutHeight: true),
              style: TextStyle(fontSize: 11, height: 1.15, color: IOS27Palette.label(context)),
            ),
          ),
        ).enableMouseDrag(withScrollBar: false),
      ),
    );
  }

  Widget _buildGalleryIsOriginal(BuildContext context, GallerySearchVO gallery) {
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

  Widget _buildGallerySuperResolutionLabel(BuildContext context, GallerySearchVO gallery) {
    return GetBuilder<SuperResolutionService>(
      id: '${SuperResolutionService.superResolutionId}::${gallery.gid}',
      builder: (_) {
        SuperResolutionInfo? superResolutionInfo = superResolutionService.get(gallery.gid, SuperResolutionType.gallery);

        if (superResolutionInfo == null) {
          return const SizedBox();
        }

        final String text = superResolutionInfo.status == SuperResolutionStatus.paused
            ? 'AI'
            : superResolutionInfo.status == SuperResolutionStatus.success
                ? 'AI'
                : 'AI(${superResolutionInfo.imageStatuses.fold<int>(0, (previousValue, element) => previousValue + (element == SuperResolutionStatus.success ? 1 : 0))}/${superResolutionInfo.imageStatuses.length})';

        return buildDownloadMicroBadge(
          context,
          label: text,
          color: IOS27Palette.applePurple,
          strikeThrough: superResolutionInfo.status == SuperResolutionStatus.paused,
          margin: const EdgeInsets.only(right: 6),
        );
      },
    );
  }

  Widget _buildGalleryDownloadProgressText(GalleryDownloadProgress? downloadProgress, BuildContext context) {
    if (downloadProgress == null) {
      return const SizedBox();
    }

    return Text(
      '${downloadProgress.curCount}/${downloadProgress.totalCount}',
      style: TextStyle(
        fontSize: UIConfig.downloadPageCardTextSize,
        color: IOS27Palette.secondaryLabel(context),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  Widget _buildGalleryDownloadProgressIndicator(GalleryDownloadProgress? downloadProgress, BuildContext context) {
    if (downloadProgress == null || downloadProgress.downloadStatus == DownloadStatus.downloaded) {
      return const SizedBox();
    }

    final double progress = downloadProgress.totalCount > 0
        ? (downloadProgress.curCount / downloadProgress.totalCount).clamp(0.0, 1.0)
        : 0.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        minHeight: 3.5,
        value: progress,
        backgroundColor: IOS27Palette.fill(context),
        valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).colorScheme.primary),
      ),
    );
  }

  Widget _buildGalleryGroup(String? groupName, BuildContext context) {
    return Text(
      '${'gallery'.tr} > $groupName',
      style: TextStyle(fontSize: UIConfig.downloadPageCardTextSize, color: IOS27Palette.secondaryLabel(context)),
    );
  }

  Widget _buildArchive(BuildContext context, ArchiveSearchVO archive) {
    return Container(
      height: 168,
      decoration: buildDownloadCardDecoration(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
        child: GetBuilder<ArchiveDownloadService>(
          id: '${ArchiveDownloadService.archiveStatusId}::${archive.gid}',
          builder: (_) {
            ArchiveDownloadInfo? archiveDownloadInfo = archiveDownloadService.archiveDownloadInfos[archive.gid];
            String? groupName = archiveDownloadInfo?.group;

            return Row(
              children: [
                _buildArchiveCover(archive, context),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => logic.goToArchiveReadPage(archive),
                    onLongPressStart: (details) => logic.onLongPressArchive(context, archive, position: details.globalPosition),
                    onSecondaryTapDown: (details) => logic.onLongPressArchive(context, archive, position: details.globalPosition),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, right: 12, top: 8, bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildArchiveTitle(context, archive),
                          _buildArchiveUploader(archive, context),
                          const SizedBox(height: 4),
                          Expanded(child: buildTags(context, archive.tags)),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              EHGalleryCategoryTag(category: archive.category),
                              const Expanded(child: SizedBox()),
                              _buildArchiveIsOriginal(context, archive),
                              _buildArchiveSuperResolutionLabel(context, archive),
                              _buildArchivePublishTime(context, archive),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _buildArchiveGroup(groupName, context),
                              const Expanded(child: SizedBox()),
                              _buildArchiveDownloadProgressText(archive, archiveDownloadInfo, context),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _buildArchiveDownloadProgressIndicator(archive, archiveDownloadInfo, context),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildArchiveCover(ArchiveSearchVO archive, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => toRoute(
          Routes.details,
          arguments: DetailsPageArgument(galleryUrl: GalleryUrl.parse(archive.galleryUrl)),
        ),
        child: EHImage(
          galleryImage: GalleryImage(url: archive.coverUrl),
          containerWidth: UIConfig.downloadSearchPageCoverWidth - 10,
          containerHeight: 156,
          containerColor: IOS27Palette.cardSurface(context),
          borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
          fit: BoxFit.cover,
          maxBytes: 2 * 1024 * 1024,
        ),
      ),
    );
  }

  Widget _buildArchiveTitle(BuildContext context, ArchiveSearchVO archive) {
    return Text(
      archive.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: UIConfig.galleryCardTitleSize,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 1.2,
        color: IOS27Palette.label(context),
      ),
    );
  }

  Widget _buildArchiveUploader(ArchiveSearchVO archive, BuildContext context) {
    if (archive.uploader == null) {
      return const SizedBox();
    }

    return Text(
      archive.uploader!,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: UIConfig.galleryCardTextSize, color: IOS27Palette.secondaryLabel(context)),
    );
  }

  Widget _buildArchiveIsOriginal(BuildContext context, ArchiveSearchVO archive) {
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

  Widget _buildArchiveSuperResolutionLabel(BuildContext context, ArchiveSearchVO archive) {
    return GetBuilder<SuperResolutionService>(
      id: '${SuperResolutionService.superResolutionId}::${archive.gid}',
      builder: (_) {
        SuperResolutionInfo? superResolutionInfo = superResolutionService.get(archive.gid, SuperResolutionType.archive);

        if (superResolutionInfo == null) {
          return const SizedBox();
        }

        final String text = superResolutionInfo.status == SuperResolutionStatus.paused
            ? 'AI'
            : superResolutionInfo.status == SuperResolutionStatus.success
                ? 'AI'
                : 'AI(${superResolutionInfo.imageStatuses.fold<int>(0, (previousValue, element) => previousValue + (element == SuperResolutionStatus.success ? 1 : 0))}/${superResolutionInfo.imageStatuses.length})';

        return buildDownloadMicroBadge(
          context,
          label: text,
          color: IOS27Palette.applePurple,
          strikeThrough: superResolutionInfo.status == SuperResolutionStatus.paused,
          margin: const EdgeInsets.only(right: 6),
        );
      },
    );
  }

  Widget _buildArchivePublishTime(BuildContext context, ArchiveSearchVO archive) {
    return Text(
      DateUtil.transformUtc2LocalTimeString(archive.publishTime),
      style: TextStyle(
        fontSize: UIConfig.downloadPageCardTextSize,
        color: IOS27Palette.secondaryLabel(context),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  Widget _buildArchiveGroup(String? groupName, BuildContext context) {
    return Text(
      '${'archive'.tr} > $groupName',
      style: TextStyle(fontSize: UIConfig.downloadPageCardTextSize, color: IOS27Palette.secondaryLabel(context)),
    );
  }

  Widget _buildArchiveDownloadProgressText(ArchiveSearchVO archive, ArchiveDownloadInfo? archiveDownloadInfo, BuildContext context) {
    if (archiveDownloadInfo == null || archiveDownloadInfo.archiveStatus.code > ArchiveStatus.downloading.code) {
      return const SizedBox();
    }

    return GetBuilder<ArchiveDownloadService>(
      id: '${ArchiveDownloadService.archiveSpeedComputerId}::${archive.gid}::${archive.isOriginal}',
      builder: (_) => Text(
        '${byte2String(archiveDownloadInfo.speedComputer.downloadedBytes.toDouble())}/${byte2String(archiveDownloadInfo.size.toDouble())}',
        style: TextStyle(
          fontSize: UIConfig.downloadPageCardTextSize,
          color: IOS27Palette.secondaryLabel(context),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _buildArchiveDownloadProgressIndicator(ArchiveSearchVO archive, ArchiveDownloadInfo? archiveDownloadInfo, BuildContext context) {
    if (archiveDownloadInfo == null || archiveDownloadInfo.archiveStatus.code > ArchiveStatus.downloading.code) {
      return const SizedBox();
    }

    return ClipRRect(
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
    );
  }
}

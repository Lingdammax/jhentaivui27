import 'dart:async';

import 'package:animate_do/animate_do.dart';
import 'package:blur/blur.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/model/gallery.dart';
import 'package:jhentai/src/model/gallery_tag.dart';
import 'package:jhentai/src/setting/preference_setting.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:waterfall_flow/waterfall_flow.dart';

import '../consts/locale_consts.dart';
import '../utils/date_util.dart';
import 'eh_image.dart';
import 'eh_tag.dart';
import 'eh_gallery_category_tag.dart';
import '../service/read_progress_service.dart';

typedef CardCallback = FutureOr<void> Function(Gallery gallery);
typedef CardContextMenuCallback = void Function(Gallery gallery, Offset position);

class EHGalleryListCard extends StatelessWidget {
  final Gallery gallery;
  final bool downloaded;
  final ListMode listMode;
  final CardCallback handleTapCard;
  final CardContextMenuCallback? handleLongPressCard;
  final CardContextMenuCallback? handleSecondaryTapCard;
  final bool withTags;

  const EHGalleryListCard({
    Key? key,
    required this.gallery,
    required this.downloaded,
    required this.listMode,
    required this.handleTapCard,
    this.withTags = true,
    this.handleLongPressCard,
    this.handleSecondaryTapCard,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => handleTapCard(gallery),
      onLongPressStart: handleLongPressCard == null ? null : (details) => handleLongPressCard!(gallery, details.globalPosition),
      onSecondaryTapDown: handleSecondaryTapCard == null ? null : (details) => handleSecondaryTapCard!(gallery, details.globalPosition),
      child: FadeIn(
        duration: const Duration(milliseconds: 100),
        child: SizedBox(
          height: withTags ? UIConfig.galleryCardHeight : UIConfig.galleryCardHeightWithoutTags,
          child: listMode == ListMode.flat || listMode == ListMode.flatWithoutTags ? buildFlatGalleryCard(context) : buildRoundGalleryCard(context),
        ),
      ),
    );
  }

  Widget buildRoundGalleryCard(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    return Container(
      decoration: BoxDecoration(
        color: IOS27Palette.cardSurface(context),
        borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.045),
          width: 0.5,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: UIConfig.galleryCardShadowColor(context),
                  blurRadius: 14,
                  spreadRadius: -2,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
        child: buildFlatGalleryCard(context),
      ),
    );
  }

  Widget buildFlatGalleryCard(BuildContext context) {
    List<Widget> children = [
      buildGalleryCardCover(context),
      Expanded(
        child: buildGalleryCardInfo(context).paddingOnly(left: 10, right: 12, top: 8, bottom: 7),
      ),
    ];

    if (styleSetting.moveCover2RightSide.isTrue) {
      children = children.reversed.toList();
    }

    Widget child = ColoredBox(
      color: listMode == ListMode.flat || listMode == ListMode.flatWithoutTags
          ? UIConfig.backGroundColor(context)
          : IOS27Palette.cardSurface(context),
      child: Row(children: children),
    );

    if (gallery.blockedByLocalRules) {
      child = Blur(
        blur: 8,
        blurColor: UIConfig.backGroundColor(context),
        colorOpacity: 0.7,
        child: child,
        overlay: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(CupertinoIcons.eye_slash, size: UIConfig.galleryCardFilteredIconSize, color: UIConfig.onBackGroundColor(context)),
            Text('filtered'.tr, style: TextStyle(color: UIConfig.onBackGroundColor(context))),
          ],
        ),
      );
    }

    return child;
  }

  Widget buildGalleryCardCover(BuildContext context) {
    final double cardHeight = withTags ? UIConfig.galleryCardHeight : UIConfig.galleryCardHeightWithoutTags;
    final double coverWidth = withTags ? UIConfig.galleryCardCoverWidth : UIConfig.galleryCardCoverWidthWithoutTags;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: EHImage(
        galleryImage: gallery.cover,
        containerColor: IOS27Palette.fill(context).withValues(alpha: 0.45),
        containerHeight: cardHeight - 12,
        containerWidth: coverWidth - 12,
        borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
        heroTag: gallery.blockedByLocalRules ? null : gallery.cover,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget buildGalleryCardInfo(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildGalleryCardInfoHeader(context),
        if (withTags && gallery.tags.isNotEmpty) buildGalleryCardTagWaterFlow(context),
        buildGalleryInfoFooter(context),
      ],
    );
  }

  Widget buildGalleryCardInfoHeader(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          gallery.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: UIConfig.galleryCardTitleSize,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.25,
            height: 1.22,
          ),
        ),
        if (gallery.uploader != null)
          Text(
            gallery.uploader!,
            style: TextStyle(fontSize: UIConfig.galleryCardTextSize, color: UIConfig.galleryCardTextColor(context)),
          ).marginOnly(top: 2),
      ],
    );
  }

  Widget buildGalleryCardTagWaterFlow(BuildContext context) {
    List<GalleryTag> mergedList = [];
    gallery.tags.forEach((namespace, galleryTags) {
      mergedList.addAll(galleryTags);
    });
    mergedList.sort((a, b) {
      bool aWatched = a.backgroundColor != null;
      bool bWatched = b.backgroundColor != null;
      if (aWatched && !bWatched) {
        return -1;
      } else if (!aWatched && bWatched) {
        return 1;
      } else {
        return 0;
      }
    });

    return SizedBox(
      height: UIConfig.galleryCardTagsHeight,
      child: WaterfallFlow.builder(
        scrollDirection: Axis.horizontal,

        /// disable keepScrollOffset because we used [PageStorageKey], which leads to a conflict with this WaterfallFlow
        controller: ScrollController(keepScrollOffset: false),
        gridDelegate: const SliverWaterfallFlowDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
        ),
        itemCount: mergedList.length,
        itemBuilder: (_, int index) => EHTag(tag: mergedList[index]),
      ).enableMouseDrag(withScrollBar: false),
    );
  }

  Widget buildGalleryInfoFooter(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            EHGalleryCategoryTag(category: gallery.category),
            const Expanded(child: SizedBox()),
            if (gallery.pageCount != null) _buildReadingProgress(context).marginOnly(right: 8),
            if (downloaded) _buildDownloadIcon(context).marginOnly(right: 4),
            if (gallery.isFavorite) _buildFavoriteIcon().marginOnly(right: 4),
            if (gallery.language != null) _buildLanguage(context).marginOnly(right: 4),
            if (gallery.pageCount != null) _buildPageCount(context),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildRatingBar(context),
            _buildTime(context),
          ],
        ),
      ],
    );
  }

  Widget _buildRatingBar(BuildContext context) {
    return RatingBar.builder(
      unratedColor: UIConfig.galleryRatingStarUnRatedColor(context),
      initialRating: gallery.rating,
      itemCount: 5,
      allowHalfRating: true,
      itemSize: 16,
      ignoreGestures: true,
      itemBuilder: (context, _) => Icon(
        CupertinoIcons.star_fill,
        color: gallery.hasRated ? UIConfig.galleryRatingStarRatedColor(context) : UIConfig.galleryRatingStarColor,
      ),
      onRatingUpdate: (rating) {},
    );
  }

  Widget _buildReadingProgress(BuildContext context) {
    return GetBuilder<ReadProgressService>(
      init: Get.find<ReadProgressService>(),
      id: '${ReadProgressService.readProgressUpdateId}::${gallery.gid}',
      builder: (_) {
        return FutureBuilder<int>(
          future: readProgressService.getReadProgress(gallery.gid),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox.shrink();
            }

            final readIndex = snapshot.data ?? 0;

            double progress = gallery.pageCount != null && gallery.pageCount! > 0 ? ((readIndex + 1) / gallery.pageCount!).clamp(0.0, 1.0) : 0.0;

            // Don't show indicator if no progress
            if (readIndex == 0.0) {
              return const SizedBox.shrink();
            }

            return SizedBox(
              width: UIConfig.galleryCardReadProgressIndicatorSize,
              height: UIConfig.galleryCardReadProgressIndicatorSize,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 2,
                backgroundColor: UIConfig.galleryCardTextColor(context).withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(UIConfig.galleryCardTextColor(context)),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDownloadIcon(BuildContext context) =>
      Icon(CupertinoIcons.arrow_down_circle_fill, size: 12, color: UIConfig.galleryCardTextColor(context));

  Widget _buildFavoriteIcon() => Icon(CupertinoIcons.heart_fill, size: 11, color: UIConfig.favoriteTagColor[gallery.favoriteTagIndex!]);

  Text _buildPageCount(BuildContext context) =>
      Text(gallery.pageCount.toString() + 'P', style: TextStyle(fontSize: UIConfig.galleryCardTextSize, color: UIConfig.galleryCardTextColor(context)));

  Text _buildLanguage(BuildContext context) {
    return Text(
      LocaleConsts.language2Abbreviation[gallery.language] ?? '',
      style: TextStyle(fontSize: UIConfig.galleryCardTextSize, color: UIConfig.galleryCardTextColor(context)),
    );
  }

  Text _buildTime(BuildContext context) {
    return Text(
      preferenceSetting.showUtcTime.isTrue ? gallery.publishTime : DateUtil.transformUtc2LocalTimeString(gallery.publishTime),
      style: TextStyle(
          fontSize: UIConfig.galleryCardTextSize,
          color: UIConfig.galleryCardTextColor(context),
          decoration: gallery.isExpunged ? TextDecoration.lineThrough : null),
    );
  }
}

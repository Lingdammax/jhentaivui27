import 'package:flutter/rendering.dart';
import 'dart:ui';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/enum/eh_namespace.dart';
import 'package:jhentai/src/extension/string_extension.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/mixin/scroll_to_top_page_mixin.dart';
import 'package:jhentai/src/model/gallery_image.dart';
import 'package:jhentai/src/model/gallery_tag.dart';
import 'package:jhentai/src/pages/details/comment/eh_comment.dart';
import 'package:jhentai/src/pages/download/download_base_page.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/service/archive_download_service.dart';
import 'package:jhentai/src/utils/uuid_util.dart';
import 'package:jhentai/src/widget/eh_alert_dialog.dart';
import 'package:jhentai/src/widget/eh_gallery_detail_dialog.dart';
import 'package:jhentai/src/widget/eh_image.dart';
import 'package:jhentai/src/widget/eh_tag.dart';
import 'package:jhentai/src/widget/eh_thumbnail.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';

import '../../database/database.dart';
import '../../mixin/scroll_to_top_logic_mixin.dart';
import '../../mixin/scroll_to_top_state_mixin.dart';
import '../../service/gallery_download/gallery_download_service.dart';
import '../../setting/preference_setting.dart';
import '../../setting/style_setting.dart';
import '../../utils/date_util.dart';
import '../../utils/route_util.dart';
import '../../utils/search_util.dart';
import '../../utils/string_uril.dart';
import '../../widget/eh_gallery_category_tag.dart';
import 'details_page_logic.dart';
import 'details_page_state.dart';

class DetailsPage extends StatelessWidget with Scroll2TopPageMixin {
  final String tag = newUUID();
  final bool enableLocalTitleBlocking;

  late final DetailsPageLogic logic;
  late final DetailsPageState state;

  @override
  Scroll2TopLogicMixin get scroll2TopLogic => logic;

  @override
  Scroll2TopStateMixin get scroll2TopState => state;

  DetailsPage({super.key}) : enableLocalTitleBlocking = true {
    logic = Get.put(DetailsPageLogic(), tag: tag);
    state = logic.state;
  }

  DetailsPage.preview({super.key}) : enableLocalTitleBlocking = false;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      global: false,
      init: logic,
      builder: (_) => Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: IOS27Palette.groupedBackground(context),
        appBar: buildAppBar(context),

        /// The content extends under iPhone Duo's vertical bar while the app bar and the floating button keep avoiding it, see
        /// [EHPage.extendIntoVerticalBar]. Builder reads the padding below Scaffold, which includes the top inset for the body.
        body: Builder(
          builder: (context) => MediaQuery.removePadding(context: context, removeLeft: true, removeRight: true, child: buildBody(context)),
        ),
        floatingActionButton: buildFloatingActionButton(),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final bool showBack = LiquidGlassAppBar.shouldImplyBackButton(context);

    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      toolbarHeight: 52,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leadingWidth: showBack ? 56 : null,
      leading: showBack
          ? Center(
              child: LiquidGlassIconButton(
                size: 36,
                icon: const Icon(CupertinoIcons.chevron_back, size: 19),
                onPressed: () => backRoute(currentRoute: Routes.details),
              ),
            )
          : null,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: IOS27Palette.groupedBackground(context).withValues(alpha: isDark ? 0.50 : 0.65),
              border: Border(
                bottom: BorderSide(
                  color: IOS27Palette.separator(context).withValues(alpha: 0.25),
                  width: 0.5,
                ),
              ),
            ),
          ),
        ),
      ),
      title: AnimatedBuilder(
        animation: state.scrollController,
        builder: (context, child) {
          final bool showTitle = state.scrollController.hasClients && state.scrollController.offset > 90;
          return AnimatedOpacity(
            opacity: showTitle ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: child,
          );
        },
        child: GetBuilder<DetailsPageLogic>(
          id: DetailsPageLogic.galleryId,
          global: false,
          init: logic,
          builder: (_) => Text(
            logic.mainTitleText.breakWord,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: IOS27Palette.label(context)),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Center(child: _buildMenuButton(context)),
        ),
      ],
    );
  }

  Widget _buildMenuButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        if (state.galleryDetails == null && state.galleryMetadata == null) {
          return const SizedBox();
        }

        return GetBuilder<ArchiveDownloadService>(
          id: '${ArchiveDownloadService.archiveStatusId}::${state.galleryUrl.gid}',
          builder: (_) => GetBuilder<GalleryDownloadService>(
            id: '${galleryDownloadService.galleryDownloadProgressId}::${state.galleryUrl.gid}',
            builder: (_) {
              bool containGallery = galleryDownloadService.containGallery(state.galleryUrl.gid);
              bool containArchive = archiveDownloadService.containArchive(state.galleryUrl.gid);

              return PopupMenuButton(
                tooltip: '',
                elevation: 14,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: IOS27Palette.separator(context).withValues(alpha: 0.35),
                    width: 0.5,
                  ),
                ),
                color: IOS27Palette.elevatedSurface(context).withValues(alpha: 0.96),
                child: LiquidGlassContainer(
                  width: 36,
                  height: 36,
                  borderRadius: 18,
                  blurSigma: 18,
                  refraction: 10,
                  chromatic: 1.2,
                  alignment: Alignment.center,
                  child: Icon(CupertinoIcons.ellipsis, size: 18, color: IOS27Palette.label(context)),
                ),
                itemBuilder: (context) {
                  return [
                    if (state.galleryDetails != null)
                      PopupMenuItem(
                        value: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [Text('jump'.tr), const Icon(CupertinoIcons.paperplane, size: 18)],
                        ),
                      ),
                    PopupMenuItem(
                      value: 1,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [Text('share'.tr), const Icon(CupertinoIcons.share, size: 18)],
                      ),
                    ),
                    if (state.galleryDetails != null)
                      PopupMenuItem(
                        value: 2,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [Text('addTag'.tr), const Icon(CupertinoIcons.bookmark, size: 18)],
                        ),
                      ),
                    if (containGallery || containArchive)
                      PopupMenuItem(
                        value: 3,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [Text('delete'.tr), Icon(CupertinoIcons.trash, size: 18, color: IOS27Palette.appleRed(context))],
                        ),
                      ),
                    if (state.galleryDetails?.parentGalleryUrl != null || (state.galleryDetails?.childrenGalleries?.isNotEmpty ?? false))
                      PopupMenuItem(
                        value: 4,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [Text('history'.tr), const Icon(CupertinoIcons.clock, size: 18)],
                        ),
                      ),
                    if (state.galleryDetails != null)
                      PopupMenuItem(
                        value: 5,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [Text('blockThisGallery'.tr), const Icon(CupertinoIcons.nosign, size: 18)],
                        ),
                      ),
                    PopupMenuItem(
                      value: 6,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [Text('resetReadProgress'.tr), const Icon(CupertinoIcons.arrow_counterclockwise, size: 18)],
                      ),
                    ),
                  ];
                },
                onSelected: (value) {
                  if (value == 0) {
                    logic.handleTapJumpButton();
                  }
                  if (value == 1) {
                    logic.shareGallery();
                  }
                  if (value == 2) {
                    logic.handleAddTag(context);
                  }
                  if (value == 3) {
                    logic.handleTapDeleteDownload(
                      context,
                      state.galleryUrl.gid,
                      containGallery ? DownloadPageGalleryType.download : DownloadPageGalleryType.archive,
                    );
                  }
                  if (value == 4) {
                    logic.handleTapHistoryButton(context);
                  }
                  if (value == 5) {
                    logic.blockGallery();
                  }
                  if (value == 6) {
                    logic.handleResetReadProgress();
                  }
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget buildBody(BuildContext context) {
    return NotificationListener<UserScrollNotification>(
      onNotification: logic.onUserScroll,
      child: EHWheelSpeedController(
        controller: state.scrollController,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          scrollBehavior: UIConfig.scrollBehaviourWithScrollBarWithMouse,
          controller: state.scrollController,
          scrollCacheExtent: const ScrollCacheExtent.pixels(250),
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).top)),
            CupertinoSliverRefreshControl(onRefresh: logic.handleRefresh),
            if (preferenceSetting.showAllGalleryTitles.isTrue) _buildSubTitle(context),
            buildDetail(context),
            buildDivider(),
            buildNewVersionHint(),
            buildActions(context),
            buildCopyRightRemovedHint(),
            buildLoadingDetailsIndicator(),
            buildTags(),
            buildComments(),
            buildThumbnails(),
            buildLoadingThumbnailIndicator(context),
          ],
        ),
      ),
    );
  }

  Widget buildDetail(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        height: UIConfig.detailsPageHeaderHeight,
        margin: const EdgeInsets.only(top: 12, left: UIConfig.detailPagePadding, right: UIConfig.detailPagePadding),
        child: Row(
          children: [
            _buildCover(context),
            const SizedBox(width: 10),
            Expanded(child: _buildInfo(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildCover(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.galleryId,
      global: false,
      init: logic,
      builder: (_) {
        GalleryImage? cover = state.galleryDetails?.cover ?? state.gallery?.cover ?? state.galleryMetadata?.cover;

        if (cover == null) {
          return Container(
            height: UIConfig.detailsPageCoverHeight,
            width: UIConfig.detailsPageCoverWidth,
            alignment: Alignment.center,
            child: UIConfig.loadingAnimation(context),
          );
        }

        return GestureDetector(
          onTap: () => toRoute(Routes.singleImagePage, arguments: cover),
          child: EHImage(
            galleryImage: cover,
            containerHeight: UIConfig.detailsPageCoverHeight,
            containerWidth: UIConfig.detailsPageCoverWidth,
            borderRadius: BorderRadius.circular(IOS27Palette.innerMediaRadius),
            heroTag: cover,
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: IOS27Palette.isDark(context) ? 0.45 : 0.16),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTitle(),
        const SizedBox(height: 4),
        _buildUploader(context),
        const Expanded(child: SizedBox()),
        _buildDataInfo(context),
        const SizedBox(height: 4),
        _buildRatingAndCategory(context),
      ],
    );
  }

  Widget _buildTitle() {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.galleryId,
      global: false,
      init: logic,
      builder: (_) {
        return SelectableText(
          logic.mainTitleText,
          minLines: 1,
          maxLines: 5,
          style: const TextStyle(
            fontSize: UIConfig.detailsPageTitleTextSize,
            letterSpacing: UIConfig.detailsPageTitleLetterSpacing,
            height: UIConfig.detailsPageTitleTextHeight,
          ),
          contextMenuBuilder: (BuildContext context, EditableTextState editableTextState) {
            AdaptiveTextSelectionToolbar toolbar = AdaptiveTextSelectionToolbar.buttonItems(
              buttonItems: editableTextState.contextMenuButtonItems,
              anchors: editableTextState.contextMenuAnchors,
            );

            _appendTitleContextMenuItems(toolbar, editableTextState);

            return toolbar;
          },
        ).enableMouseDrag(withScrollBar: false);
      },
    );
  }

  Widget _buildSubTitle(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: UIConfig.detailPagePadding),
        alignment: Alignment.centerLeft,
        child: GetBuilder<DetailsPageLogic>(
          id: DetailsPageLogic.detailsId,
          global: false,
          init: logic,
          builder: (_) {
            if (state.galleryDetails == null && state.galleryMetadata == null) {
              return const AnimatedSwitcher(duration: Duration(milliseconds: UIConfig.detailsPageAnimationDuration), child: SizedBox());
            }

            String? subTitle;
            if (state.galleryDetails?.japaneseTitle != null && state.galleryDetails!.japaneseTitle! != logic.mainTitleText) {
              subTitle = state.galleryDetails!.japaneseTitle;
            } else if (state.galleryDetails?.rawTitle != null && state.galleryDetails!.rawTitle != logic.mainTitleText) {
              subTitle = state.galleryDetails!.rawTitle;
            } else if (state.galleryMetadata?.title != null && state.galleryMetadata!.title != logic.mainTitleText) {
              subTitle = state.galleryMetadata!.title;
            } else if (state.galleryMetadata?.japaneseTitle != null && state.galleryMetadata!.japaneseTitle != logic.mainTitleText) {
              subTitle = state.galleryMetadata!.japaneseTitle;
            }

            if (subTitle == null) {
              return const AnimatedSwitcher(duration: Duration(milliseconds: UIConfig.detailsPageAnimationDuration), child: SizedBox());
            }

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
              child: SelectableText(
                subTitle,
                minLines: 1,
                maxLines: 2,
                style: UIConfig.detailsPageSubTitleTextStyle(context),
                contextMenuBuilder: (BuildContext context, EditableTextState editableTextState) {
                  AdaptiveTextSelectionToolbar toolbar = AdaptiveTextSelectionToolbar.buttonItems(
                    buttonItems: editableTextState.contextMenuButtonItems,
                    anchors: editableTextState.contextMenuAnchors,
                  );

                  _appendTitleContextMenuItems(toolbar, editableTextState);

                  return toolbar;
                },
              ),
            );
          },
        ),
      ),
    );
  }

  void _appendTitleContextMenuItems(
    AdaptiveTextSelectionToolbar toolbar,
    EditableTextState editableTextState,
  ) {
    TextEditingValue editingValue = editableTextState.currentTextEditingValue;
    if (editingValue.selection.isCollapsed) {
      return;
    }

    String rawSelectedText = editingValue.selection.textInside(editingValue.text);
    toolbar.buttonItems?.add(
      ContextMenuButtonItem(
        label: 'search'.tr,
        onPressed: () {
          ContextMenuController.removeAny();
          newSearch(keyword: rawSelectedText, forceNewRoute: true);
        },
      ),
    );

    String selectedText = rawSelectedText.trim();
    if (!enableLocalTitleBlocking || selectedText.isEmpty) {
      return;
    }

    toolbar.buttonItems?.add(
      ContextMenuButtonItem(
        label: 'blockTitleLocally'.tr,
        onPressed: () {
          ContextMenuController.removeAny();
          logic.blockTitle(selectedText);
        },
      ),
    );
  }

  Widget _buildUploader(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.uploaderId,
      global: false,
      init: logic,
      builder: (_) {
        return GestureDetector(
          onLongPress: isEmptyOrNull(logic.uploader)
              ? null
              : () async {
                  bool? result = await showDialog(context: context, builder: (_) => EHDialog(title: 'blockUploaderLocally'.tr + '?'));
                  if (result == true) {
                    logic.blockUploader(logic.uploader);
                  }
                },
          child: SelectableText(
            logic.uploader,
            style: TextStyle(fontSize: UIConfig.detailsPageUploaderTextSize, color: UIConfig.detailsPageUploaderTextColor(context)),
            onTap: logic.searchUploader,
            contextMenuBuilder: (BuildContext context, EditableTextState editableTextState) {
              AdaptiveTextSelectionToolbar toolbar = AdaptiveTextSelectionToolbar.editableText(
                editableTextState: editableTextState,
              );

              toolbar.buttonItems?.add(
                ContextMenuButtonItem(
                  label: 'blockUploaderLocally'.tr,
                  onPressed: () {
                    ContextMenuController.removeAny();
                    logic.blockUploader(logic.uploader);
                  },
                ),
              );

              return toolbar;
            },
          ),
        );
      },
    );
  }

  Widget _buildDataInfo(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (state.galleryDetails != null) {
          Get.dialog(EHGalleryDetailDialog(galleryDetail: state.galleryDetails!));
        }
      },
      child: styleSetting.isInMobileLayout ? _buildInfoInThreeRows(context) : _buildInfoInTwoRows(),
    );
  }

  Widget _buildInfoInTwoRows() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double iconSize = 10 + constraints.maxWidth / 120;
        final double textSize = 6 + constraints.maxWidth / 120;
        final double space = 4 / 3 + constraints.maxWidth / 300;

        return DefaultTextStyle(
          style: DefaultTextStyle.of(context).style.copyWith(fontSize: textSize),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(flex: 9, child: _buildLanguage(iconSize, space, context)),
                  Expanded(flex: 7, child: _buildFavoriteCount(iconSize, space, context)),
                  Expanded(flex: 10, child: _buildSize(iconSize, space, context)),
                ],
              ),
              SizedBox(height: space),
              Row(
                children: [
                  Expanded(flex: 9, child: _buildPageCount(iconSize, space, context)),
                  Expanded(flex: 7, child: _buildRatingCount(iconSize, space, context)),
                  Expanded(flex: 10, child: _buildPublishTime(iconSize, space, context)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoInThreeRows(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLanguage(UIConfig.detailsPageInfoIconSize, 2, context),
              const SizedBox(height: 2),
              _buildRatingCount(UIConfig.detailsPageInfoIconSize, 2, context),
              const SizedBox(height: 2),
              _buildPageCount(UIConfig.detailsPageInfoIconSize, 2, context),
            ],
          ),
        ),
        Expanded(
          flex: 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSize(UIConfig.detailsPageInfoIconSize, 2, context),
              const SizedBox(height: 2),
              _buildFavoriteCount(UIConfig.detailsPageInfoIconSize, 2, context),
              const SizedBox(height: 2),
              _buildPublishTime(UIConfig.detailsPageInfoIconSize, 2, context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLanguage(double iconSize, double space, BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.languageId,
      global: false,
      init: logic,
      builder: (_) {
        String language;
        if (state.galleryDetails != null) {
          language = state.galleryDetails!.language.capitalizeFirst!;
        } else if (state.gallery?.language != null) {
          language = state.gallery!.language!.capitalizeFirst!;
        } else if (state.gallery?.tags.isNotEmpty ?? false) {
          language = 'Japanese';
        } else if (state.galleryMetadata?.language != null) {
          language = state.galleryMetadata!.language.capitalizeFirst!;
        } else {
          language = '...';
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.globe, size: iconSize, color: UIConfig.detailsPageIconColor(context)),
            SizedBox(width: space),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
              child: Text(
                language,
                key: ValueKey(language),
                style: const TextStyle(fontSize: UIConfig.detailsPageInfoTextSize),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFavoriteCount(double iconSize, double space, BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.heart_fill, size: iconSize, color: UIConfig.detailsPageIconColor(context)),
          SizedBox(width: space),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
            child: Text(
              state.galleryDetails?.favoriteCount.toString() ?? '...',
              key: ValueKey(state.galleryDetails?.favoriteCount.toString() ?? '...'),
              style: const TextStyle(fontSize: UIConfig.detailsPageInfoTextSize),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSize(double iconSize, double space, BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        String size = state.galleryDetails?.size ?? state.galleryMetadata?.size ?? '...';

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.archivebox, size: iconSize, color: UIConfig.detailsPageIconColor(context)),
            SizedBox(width: space),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
              child: Text(
                size,
                key: ValueKey(size),
                style: const TextStyle(fontSize: UIConfig.detailsPageInfoTextSize),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildPageCount(double iconSize, double space, BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.pageCountId,
      global: false,
      init: logic,
      builder: (_) {
        String pageCount =
            state.galleryDetails?.pageCount.toString() ?? state.gallery?.pageCount?.toString() ?? state.galleryMetadata?.pageCount.toString() ?? '...';

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.doc_on_doc, size: iconSize, color: UIConfig.detailsPageIconColor(context)),
            SizedBox(width: space),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
              child: Text(
                pageCount,
                key: ValueKey(pageCount),
                style: const TextStyle(fontSize: UIConfig.detailsPageInfoTextSize),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildRatingCount(double iconSize, double space, BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        String ratingCount = state.galleryDetails?.ratingCount.toString() ?? '...';

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.star_fill, size: iconSize, color: UIConfig.detailsPageIconColor(context)),
            SizedBox(width: space),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
              child: Text(
                ratingCount,
                key: ValueKey(ratingCount),
                style: const TextStyle(fontSize: UIConfig.detailsPageInfoTextSize),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildPublishTime(double iconSize, double space, BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.galleryId,
      global: false,
      init: logic,
      builder: (_) {
        String? publishTime = state.galleryDetails != null
            ? state.galleryDetails!.publishTime
            : state.gallery != null
                ? state.gallery!.publishTime
                : state.galleryMetadata?.publishTime;
        if (publishTime != null && preferenceSetting.showUtcTime.isFalse) {
          publishTime = DateUtil.transformUtc2LocalTimeString(publishTime);
        }
        publishTime ??= '...';

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.clock, size: iconSize, color: UIConfig.detailsPageIconColor(context)),
            SizedBox(width: space),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
              child: Text(
                publishTime,
                key: ValueKey(publishTime),
                style: const TextStyle(fontSize: UIConfig.detailsPageInfoTextSize),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildRatingAndCategory(BuildContext context) {
    return Row(
      children: [
        _buildRatingBar(context),
        const SizedBox(width: 4),
        _buildRealRating(),
        const SizedBox(height: 1),
        const Expanded(child: SizedBox()),
        _buildCategory(),
      ],
    );
  }

  Widget _buildRatingBar(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.ratingId,
      global: false,
      init: logic,
      builder: (_) {
        bool hasRated = state.galleryDetails?.hasRated ?? state.gallery?.hasRated ?? false;
        double? rating = state.galleryDetails?.rating ?? state.gallery?.rating ?? state.galleryMetadata?.rating;

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
          child: rating == null
              ? RatingBar.builder(
                  unratedColor: UIConfig.galleryRatingStarUnRatedColor(context),
                  initialRating: 0,
                  itemCount: 5,
                  allowHalfRating: true,
                  itemSize: 15,
                  ignoreGestures: true,
                  itemBuilder: (context, index) => const Icon(CupertinoIcons.star_fill),
                  onRatingUpdate: (_) {},
                )
              : KeyedSubtree(
                  child: RatingBar.builder(
                    unratedColor: UIConfig.galleryRatingStarUnRatedColor(context),
                    initialRating: rating,
                    itemCount: 5,
                    allowHalfRating: true,
                    itemSize: 15,
                    ignoreGestures: true,
                    itemBuilder: (context, index) => Icon(
                      CupertinoIcons.star_fill,
                      color: hasRated ? UIConfig.galleryRatingStarRatedColor(context) : UIConfig.galleryRatingStarColor,
                    ),
                    onRatingUpdate: (_) {},
                  ),
                ),
        );
      },
    );
  }

  Widget _buildRealRating() {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        String realRating = state.galleryDetails?.realRating.toString() ?? state.galleryMetadata?.rating.toString() ?? '...';

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
          child: Text(
            realRating,
            key: Key(realRating),
            style: const TextStyle(
              fontSize: UIConfig.detailsPageRatingTextSize,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategory() {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.galleryId,
      global: false,
      init: logic,
      builder: (_) {
        String? category = state.galleryDetails?.category ?? state.gallery?.category ?? state.galleryMetadata?.category;

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: UIConfig.detailsPageAnimationDuration),
          child: category == null
              ? const EHGalleryCategoryTag(
                  enabled: false,
                  category: '               ',
                  padding: EdgeInsets.symmetric(vertical: 3, horizontal: 7),
                  textStyle: TextStyle(fontSize: UIConfig.detailsPageRatingTextSize, fontWeight: FontWeight.w600, color: UIConfig.galleryCategoryTagTextColor, height: 1.05),
                )
              : EHGalleryCategoryTag(
                  category: category,
                  padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 7),
                  textStyle: const TextStyle(fontSize: UIConfig.detailsPageRatingTextSize, fontWeight: FontWeight.w600, color: UIConfig.galleryCategoryTagTextColor, height: 1.05),
                ),
        );
      },
    );
  }

  Widget buildDivider() {
    return SliverToBoxAdapter(
      child: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.only(top: 14, left: UIConfig.detailPagePadding, right: UIConfig.detailPagePadding),
          child: Divider(
            height: 0.5,
            thickness: 0.5,
            color: IOS27Palette.separator(context).withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }

  Widget buildNewVersionHint() {
    return SliverToBoxAdapter(
      child: GetBuilder<DetailsPageLogic>(
        id: DetailsPageLogic.detailsId,
        global: false,
        init: logic,
        builder: (_) {
          if (state.galleryDetails?.newVersionGalleryUrl == null) {
            return const SizedBox();
          }

          return Container(
            height: UIConfig.detailsPageNewVersionHintHeight,
            margin: const EdgeInsets.only(top: 12),
            child: FadeIn(
              child: TextButton(
                child: Text('thisGalleryHasANewVersion'.tr),
                onPressed: () => toRoute(
                  Routes.details,
                  arguments: DetailsPageArgument(galleryUrl: state.galleryDetails!.newVersionGalleryUrl!),
                  offAllBefore: false,
                  preventDuplicates: false,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildActions(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 12, left: UIConfig.detailPagePadding, right: UIConfig.detailPagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(flex: 2, child: _buildReadButton(context)),
                const SizedBox(width: 8),
                Expanded(flex: 1, child: _buildDownloadButton(context)),
                const SizedBox(width: 8),
                Expanded(flex: 1, child: _buildFavoriteButton(context)),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: IOS27Palette.cardSurface(context),
                borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.04),
                  width: 0.5,
                ),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.035),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                children: [
                  Expanded(child: _buildRatingButton(context)),
                  Expanded(child: _buildArchiveButton(context)),
                  Expanded(child: _buildHHButton(context)),
                  Expanded(child: _buildSimilarButton(context)),
                  Expanded(child: _buildTorrentButton(context)),
                  // Expanded(child: _buildStatisticButton(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.pageCountId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails?.pageCount == null && state.gallery?.pageCount == null && state.galleryMetadata?.pageCount == null;

        return GetBuilder<DetailsPageLogic>(
          id: DetailsPageLogic.readButtonId,
          global: false,
          init: logic,
          builder: (_) {
            Future<int> future = logic.getReadIndexRecord();
            return FutureBuilder(
              future: future,
              initialData: 0,
              builder: (_, AsyncSnapshot<int> snapshot) {
                int readIndexRecord = snapshot.data ?? 0;
                String text = readIndexRecord == 0 ? 'read'.tr : '${'read'.tr} · P${readIndexRecord + 1}';
                final bool isDark = IOS27Palette.isDark(context);
                final Color accent = Theme.of(context).colorScheme.primary;
                final Color bgColor = disabled ? IOS27Palette.fill(context) : accent;
                final Color fgColor = disabled ? IOS27Palette.tertiaryLabel(context) : Colors.white;

                return MouseRegion(
                  cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: disabled
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            logic.goToReadPage();
                          },
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
                        boxShadow: disabled
                            ? null
                            : [
                                BoxShadow(
                                  color: accent.withValues(alpha: isDark ? 0.34 : 0.24),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(CupertinoIcons.book_fill, size: 17, color: fgColor),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: fgColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildDownloadButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.pageCountId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails?.pageCount == null && state.gallery?.pageCount == null;

        return GetBuilder<GalleryDownloadService>(
          id: '${galleryDownloadService.galleryDownloadProgressId}::${state.galleryUrl.gid}',
          builder: (_) {
            GalleryDownloadProgress? downloadProgress = galleryDownloadService.galleryDownloadInfos[state.galleryUrl.gid]?.downloadProgress;

            String text = downloadProgress == null
                ? 'download'.tr
                : downloadProgress.downloadStatus == DownloadStatus.paused
                    ? 'resume'.tr
                    : downloadProgress.downloadStatus == DownloadStatus.downloading
                        ? 'pause'.tr
                        : state.galleryDetails?.newVersionGalleryUrl == null
                            ? 'finished'.tr
                            : 'update'.tr;

            final Color accent = Theme.of(context).colorScheme.primary;
            final Color iconColor = disabled
                ? IOS27Palette.tertiaryLabel(context)
                : downloadProgress == null
                    ? accent
                    : downloadProgress.downloadStatus == DownloadStatus.downloaded && state.galleryDetails?.newVersionGalleryUrl != null
                        ? UIConfig.alertColor(context)
                        : UIConfig.resumePauseButtonColor(context);

            final IconData iconData = downloadProgress == null
                ? CupertinoIcons.arrow_down_circle
                : downloadProgress.downloadStatus == DownloadStatus.paused
                    ? CupertinoIcons.play_circle
                    : downloadProgress.downloadStatus == DownloadStatus.downloading
                        ? CupertinoIcons.pause_circle
                        : state.galleryDetails?.newVersionGalleryUrl == null
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.sparkles;

            return _IOS27GlassPillAction(
              icon: Icon(iconData, size: 18, color: iconColor),
              label: text,
              disabled: disabled,
              onTap: disabled ? null : logic.handleTapDownload,
              onLongPress: () => toRoute(Routes.download),
              onSecondaryTap: () => toRoute(Routes.download),
            );
          },
        );
      },
    );
  }

  Widget _buildFavoriteButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.favoriteId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails == null && state.gallery == null;
        int? favoriteTagIndex = state.galleryDetails?.favoriteTagIndex ?? state.gallery?.favoriteTagIndex;
        String? favoriteTagName = state.galleryDetails?.favoriteTagName ?? state.gallery?.favoriteTagName;
        final Color accent = Theme.of(context).colorScheme.primary;

        return SizedBox(
          height: 46,
          child: LoadingStateIndicator(
            loadingState: state.favoriteState,
            useCupertinoIndicator: true,
            idleWidgetBuilder: () => _IOS27GlassPillAction(
              icon: Icon(
                favoriteTagIndex != null ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                size: 18,
                color: disabled
                    ? IOS27Palette.tertiaryLabel(context)
                    : favoriteTagIndex != null
                        ? UIConfig.favoriteTagColor[favoriteTagIndex]
                        : accent,
              ),
              label: favoriteTagName ?? 'favorite'.tr,
              disabled: disabled,
              onTap: disabled ? null : () => logic.handleTapFavorite(useDefault: preferenceSetting.enableDefaultFavorite.isTrue),
              onLongPress: disabled || preferenceSetting.enableDefaultFavorite.isFalse ? null : () => logic.handleTapFavorite(useDefault: false),
              onSecondaryTap: disabled || preferenceSetting.enableDefaultFavorite.isFalse ? null : () => logic.handleTapFavorite(useDefault: false),
            ),
            errorWidgetSameWithIdle: true,
          ),
        );
      },
    );
  }

  Widget _buildRatingButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.ratingId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails == null && state.gallery == null;
        bool hasRated = state.galleryDetails?.hasRated ?? state.gallery?.hasRated ?? false;
        double? rating = state.galleryDetails?.rating ?? state.gallery?.rating ?? state.galleryMetadata?.rating;
        final Color accent = Theme.of(context).colorScheme.primary;

        return LoadingStateIndicator(
          loadingState: state.ratingState,
          useCupertinoIndicator: true,
          idleWidgetBuilder: () => _IOS27SecondaryActionTile(
            icon: Icon(
              hasRated ? CupertinoIcons.star_fill : CupertinoIcons.star,
              size: 20,
              color: disabled
                  ? IOS27Palette.tertiaryLabel(context)
                  : hasRated
                      ? UIConfig.alertColor(context)
                      : accent,
            ),
            label: hasRated ? rating!.toString() : 'rating'.tr,
            disabled: disabled,
            onTap: disabled ? null : logic.handleTapRating,
          ),
          errorWidgetSameWithIdle: true,
        );
      },
    );
  }

  Widget _buildArchiveButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails == null;

        return GetBuilder<ArchiveDownloadService>(
          id: '${ArchiveDownloadService.archiveStatusId}::${state.galleryUrl.gid}',
          builder: (_) {
            ArchiveStatus? archiveStatus = archiveDownloadService.archiveDownloadInfos[state.galleryUrl.gid]?.archiveStatus;

            String text = archiveStatus == null ? 'archive'.tr : archiveStatus.name.tr;
            final Color accent = Theme.of(context).colorScheme.primary;

            Icon icon = archiveStatus == null
                ? Icon(CupertinoIcons.archivebox, size: 20, color: disabled ? IOS27Palette.tertiaryLabel(context) : accent)
                : archiveStatus == ArchiveStatus.needReUnlock
                    ? Icon(CupertinoIcons.lock_open, size: 20, color: UIConfig.alertColor(context))
                    : archiveStatus == ArchiveStatus.paused
                        ? Icon(CupertinoIcons.play_circle, size: 20, color: UIConfig.resumePauseButtonColor(context))
                        : archiveStatus == ArchiveStatus.completed
                            ? Icon(CupertinoIcons.checkmark_circle_fill, size: 20, color: UIConfig.resumePauseButtonColor(context))
                            : Icon(CupertinoIcons.pause_circle, size: 20, color: UIConfig.resumePauseButtonColor(context));

            return _IOS27SecondaryActionTile(
              icon: icon,
              label: text,
              disabled: disabled,
              onTap: disabled ? null : () => logic.handleTapArchive(context),
              onLongPress: () => toRoute(Routes.download),
              onSecondaryTap: () => toRoute(Routes.download),
            );
          },
        );
      },
    );
  }

  Widget _buildHHButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails == null;
        final Color accent = Theme.of(context).colorScheme.primary;

        return _IOS27SecondaryActionTile(
          icon: Icon(CupertinoIcons.cloud_download, size: 20, color: disabled ? IOS27Palette.tertiaryLabel(context) : accent),
          label: 'H@H',
          disabled: disabled,
          onTap: disabled ? null : logic.handleTapHH,
        );
      },
    );
  }

  Widget _buildSimilarButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.gallery == null && state.galleryDetails == null && state.galleryMetadata == null;
        final Color accent = Theme.of(context).colorScheme.primary;

        return _IOS27SecondaryActionTile(
          icon: Icon(CupertinoIcons.search, size: 20, color: disabled ? IOS27Palette.tertiaryLabel(context) : accent),
          label: 'similar'.tr,
          disabled: disabled,
          onTap: disabled ? null : logic.searchSimilar,
        );
      },
    );
  }

  Widget _buildTorrentButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails == null || state.galleryDetails!.torrentCount == '0';
        final Color accent = Theme.of(context).colorScheme.primary;

        String text = '${'torrent'.tr}(${state.galleryDetails?.torrentCount ?? '.'})';

        return _IOS27SecondaryActionTile(
          icon: Icon(CupertinoIcons.arrow_down_doc, size: 20, color: disabled ? IOS27Palette.tertiaryLabel(context) : accent),
          label: text,
          disabled: disabled,
          onTap: disabled || state.galleryDetails!.torrentCount == '0' ? null : logic.handleTapTorrent,
        );
      },
    );
  }

  // ignore: unused_element
  Widget _buildStatisticButton(BuildContext context) {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) {
        bool disabled = state.galleryDetails == null;
        final Color accent = Theme.of(context).colorScheme.primary;

        return _IOS27SecondaryActionTile(
          icon: Icon(CupertinoIcons.chart_bar, size: 20, color: disabled ? IOS27Palette.tertiaryLabel(context) : accent),
          label: 'statistic'.tr,
          disabled: disabled,
          onTap: state.galleryDetails == null ? null : logic.handleTapStatistic,
        );
      },
    );
  }

  Widget buildLoadingDetailsIndicator() {
    return SliverToBoxAdapter(
      child: GetBuilder<DetailsPageLogic>(
        id: DetailsPageLogic.loadingStateId,
        global: false,
        init: logic,
        builder: (_) => LoadingStateIndicator(
          indicatorRadius: 16,
          idleWidgetBuilder: () => const SizedBox(),
          loadingState: state.loadingState,
          errorTapCallback: () => logic.getDetails(useCacheIfAvailable: false),
        ),
      ),
    );
  }

  Widget buildCopyRightRemovedHint() {
    return SliverToBoxAdapter(
      child: GetBuilder<DetailsPageLogic>(
        id: DetailsPageLogic.metadataId,
        global: false,
        init: logic,
        builder: (_) {
          if (state.galleryMetadata == null || state.copyRighter == null) {
            return const SizedBox();
          }
          return Container(
            height: UIConfig.detailsPageCopyRightRemovedHintHeight,
            alignment: Alignment.center,
            child: Text(state.copyRighter!, style: const TextStyle(fontSize: UIConfig.detailsPageCopyRightRemovedHintTextSize)),
          ).fadeIn().marginSymmetric(horizontal: UIConfig.detailPagePadding);
        },
      ),
    );
  }

  Widget buildTags() {
    return SliverToBoxAdapter(
      child: Builder(
        builder: (context) {
          final bool isDark = IOS27Palette.isDark(context);

          return GetBuilder<DetailsPageLogic>(
            id: DetailsPageLogic.detailsId,
            global: false,
            init: logic,
            builder: (_) {
              if (state.galleryDetails?.tags.isEmpty ?? true) {
                return const SizedBox();
              }

              final List<MapEntry<String, List<GalleryTag>>> entries = state.galleryDetails!.tags.entries.toList();

              return Container(
                margin: const EdgeInsets.only(top: 4, bottom: 10, left: UIConfig.detailPagePadding, right: UIConfig.detailPagePadding),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                decoration: BoxDecoration(
                  color: IOS27Palette.cardSurface(context),
                  borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.04),
                    width: 0.5,
                  ),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.035),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < entries.length; i++)
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCategoryTag(entries[i].key),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _buildSubTags(entries[i].value),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ).fadeIn();
            },
          );
        },
      ),
    );
  }

  Widget _buildCategoryTag(String category) {
    return EHTag(
      tag: GalleryTag(
        tagData: TagData(
          namespace: 'rows',
          key: category,
          tagName: preferenceSetting.enableTagZHTranslation.isTrue ? EHNamespace.findNameSpaceFromDescOrAbbr(category)?.chineseDesc : null,
        ),
      ),
      addNameSpaceColor: true,
    );
  }

  List<Widget> _buildSubTags(List<GalleryTag> tags) {
    return tags
        .map(
          (tag) => EHTag(
            tag: tag,
            onTap: (tag) => newSearch(keyword: '${tag.tagData.namespace}:"${tag.tagData.key}\$"', forceNewRoute: true),
            onSecondaryTap: logic.showTagDialog,
            onLongPress: logic.showTagDialog,
            showTagStatus: preferenceSetting.showGalleryTagVoteStatus.isTrue,
          ),
        )
        .toList();
  }

  Widget buildComments() {
    return SliverToBoxAdapter(
      child: Builder(
        builder: (context) {
          final bool isDark = IOS27Palette.isDark(context);
          final Color accent = Theme.of(context).colorScheme.primary;

          return GetBuilder<DetailsPageLogic>(
            id: DetailsPageLogic.detailsId,
            global: false,
            init: logic,
            builder: (_) {
              if (state.galleryDetails == null) {
                return const SizedBox();
              }

              bool disableButtons = state.galleryDetails!.comments.any((comment) => comment.fromMe);
              final bool hasComments = state.galleryDetails!.comments.isNotEmpty;
              final bool showPreviewList = preferenceSetting.showComments.isTrue && hasComments;

              return Container(
                margin: const EdgeInsets.only(top: 2, bottom: 8, left: UIConfig.detailPagePadding, right: UIConfig.detailPagePadding),
                padding: EdgeInsets.fromLTRB(14, 10, 14, showPreviewList ? 12 : 10),
                decoration: BoxDecoration(
                  color: IOS27Palette.cardSurface(context),
                  borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.04),
                    width: 0.5,
                  ),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.035),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => toRoute(Routes.comment, arguments: state.galleryDetails!.comments),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Icon(CupertinoIcons.chat_bubble_2, size: 17, color: hasComments ? accent : IOS27Palette.secondaryLabel(context)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  hasComments ? '${'allComments'.tr} (${state.galleryDetails!.comments.length})' : 'noComments'.tr,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                    color: hasComments ? IOS27Palette.label(context) : IOS27Palette.secondaryLabel(context),
                                  ),
                                ),
                              ),
                              Icon(CupertinoIcons.chevron_forward, size: 15, color: IOS27Palette.tertiaryLabel(context)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (showPreviewList) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () => toRoute(Routes.comment, arguments: state.galleryDetails!.comments),
                        child: SizedBox(
                          height: UIConfig.detailsPageCommentsRegionHeight,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.zero,
                            itemExtent: UIConfig.detailsPageCommentsWidth,
                            itemCount: state.galleryDetails!.comments.length,
                            itemBuilder: (BuildContext context, int index) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: EHComment(
                                key: ValueKey(state.galleryDetails!.comments[index].score),
                                comment: state.galleryDetails!.comments[index],
                                inDetailPage: true,
                                disableButtons: disableButtons,
                                onVoted: (bool isVotingUp, String score) => logic.onCommentVoted(state.galleryDetails!.comments[index], isVotingUp, score),
                                onBlockUser: () => logic.blockUser(state.galleryDetails!.comments[index]),
                              ),
                            ),
                          ).enableMouseDrag(withScrollBar: false),
                        ),
                      ),
                    ],
                  ],
                ),
              ).fadeIn();
            },
          );
        },
      ),
    );
  }

  Widget buildThumbnails() {
    return GetBuilder<DetailsPageLogic>(
      id: DetailsPageLogic.detailsId,
      global: false,
      init: logic,
      builder: (_) => GetBuilder<DetailsPageLogic>(
        id: DetailsPageLogic.thumbnailsId,
        global: false,
        init: logic,
        builder: (_) => SliverPadding(
          padding: const EdgeInsets.only(top: 18, left: UIConfig.detailPagePadding, right: UIConfig.detailPagePadding),
          sliver: state.galleryDetails == null
              ? const SliverToBoxAdapter()
              : SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index == state.galleryDetails!.thumbnails.length - 1 && state.loadingThumbnailsState == LoadingState.idle) {
                        SchedulerBinding.instance.addPostFrameCallback((_) {
                          logic.loadMoreThumbnails();
                        });
                      }

                      GalleryImage? downloadedImage = galleryDownloadService.galleryDownloadInfos[state.galleryUrl.gid]?.imageAtSync(index);
                      final bool isDark = IOS27Palette.isDark(context);

                      return Column(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => logic.goToReadPage(index),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.36 : 0.55),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04),
                                    width: 0.5,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                alignment: Alignment.topCenter,
                                child: LayoutBuilder(
                                  builder: (_, constraints) => downloadedImage?.downloadStatus == DownloadStatus.downloaded
                                      ? EHImage(
                                          galleryImage: downloadedImage!,
                                          containerHeight: constraints.maxHeight,
                                          containerWidth: constraints.maxWidth,
                                          fit: BoxFit.contain,
                                          borderRadius: BorderRadius.circular(12),
                                          maxBytes: 128 * 1024,
                                          disableAnimation: true,
                                        )
                                      : EHThumbnail(
                                          thumbnail: state.galleryDetails!.thumbnails[index],
                                          containerHeight: constraints.maxHeight,
                                          containerWidth: constraints.maxWidth,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            (index + 1).toString(),
                            style: TextStyle(
                              fontSize: 12,
                              color: IOS27Palette.secondaryLabel(context),
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      );
                    },
                    childCount: state.galleryDetails?.thumbnails.length ?? 0,
                  ),
                  gridDelegate: styleSetting.crossAxisCountInDetailPage.value == null
                      ? const SliverGridDelegateWithMaxCrossAxisExtent(
                          mainAxisExtent: UIConfig.detailsPageThumbnailHeight,
                          maxCrossAxisExtent: UIConfig.detailsPageThumbnailWidth,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 8,
                        )
                      : SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: styleSetting.crossAxisCountInDetailPage.value!,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 8,
                          childAspectRatio: UIConfig.detailsPageGridViewCardAspectRatio,
                        ),
                ),
        ),
      ),
    );
  }

  Widget buildLoadingThumbnailIndicator(BuildContext context) {
    return SliverToBoxAdapter(
      child: GetBuilder<DetailsPageLogic>(
        id: DetailsPageLogic.detailsId,
        global: false,
        init: logic,
        builder: (_) {
          if (state.galleryDetails == null) {
            return const SizedBox();
          }

          return GetBuilder<DetailsPageLogic>(
            id: DetailsPageLogic.loadingThumbnailsStateId,
            global: false,
            init: logic,
            builder: (_) => LoadingStateIndicator(
              loadingState: state.loadingThumbnailsState,
              errorTapCallback: logic.loadMoreThumbnails,
            ),
          ).marginOnly(bottom: 200, top: 20);
        },
      ),
    );
  }
}

class _IOS27GlassPillAction extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool disabled;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;

  const _IOS27GlassPillAction({
    required this.icon,
    required this.label,
    required this.disabled,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!.call();
              },
        onLongPress: onLongPress,
        onSecondaryTap: onSecondaryTap,
        child: LiquidGlassContainer(
          height: 46,
          borderRadius: 23,
          blurSigma: 18,
          refraction: 10,
          chromatic: 1.2,
          showShadow: false,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                    color: disabled ? IOS27Palette.tertiaryLabel(context) : IOS27Palette.label(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IOS27SecondaryActionTile extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool disabled;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;

  const _IOS27SecondaryActionTile({
    required this.icon,
    required this.label,
    required this.disabled,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!.call();
              },
        onLongPress: onLongPress,
        onSecondaryTap: onSecondaryTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  height: 1.15,
                  color: disabled ? IOS27Palette.tertiaryLabel(context) : IOS27Palette.secondaryLabel(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

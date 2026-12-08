import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/mixin/scroll_to_top_page_mixin.dart';
import 'package:jhentai/src/pages/details/thumbnails/thumbnails_page_logic.dart';
import 'package:jhentai/src/pages/details/thumbnails/thumbnails_page_state.dart';
import 'package:jhentai/src/service/gallery_download/gallery_download_service.dart';
import 'package:jhentai/src/widget/eh_image.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../config/ui_config.dart';
import '../../../mixin/scroll_to_top_logic_mixin.dart';
import '../../../mixin/scroll_to_top_state_mixin.dart';
import '../../../model/gallery_image.dart';
import '../../../setting/style_setting.dart';
import '../../../widget/eh_thumbnail.dart';
import '../../../widget/eh_wheel_speed_controller.dart';
import '../../../widget/loading_state_indicator.dart';

class ThumbnailsPage extends StatelessWidget with Scroll2TopPageMixin {
  final ThumbnailsPageLogic logic = Get.put<ThumbnailsPageLogic>(ThumbnailsPageLogic());
  final ThumbnailsPageState state = Get.find<ThumbnailsPageLogic>().state;

  @override
  Scroll2TopLogicMixin get scroll2TopLogic => logic;

  @override
  Scroll2TopStateMixin get scroll2TopState => state;

  ThumbnailsPage({Key? key}) : super(key: key);

  String get _mainTitleText =>
      logic.detailsPageState.gallery?.title ??
      logic.detailsPageState.galleryDetails?.japaneseTitle ??
      logic.detailsPageState.galleryDetails?.rawTitle ??
      logic.detailsPageState.galleryMetadata?.japaneseTitle ??
      logic.detailsPageState.galleryMetadata?.title ??
      '';

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThumbnailsPageLogic>(
      builder: (_) => Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: IOS27Palette.groupedBackground(context),
        appBar: buildAppBar(),
        body: buildBody(),
        floatingActionButton: buildFloatingActionButton(),
      ),
    );
  }

  PreferredSizeWidget buildAppBar() {
    return LiquidGlassAppBar(
      title: Text(_mainTitleText, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        LiquidGlassIconButton(
          size: 36,
          icon: const Icon(CupertinoIcons.paperplane, size: 17),
          onPressed: logic.handleTapJumpButton,
        ),
      ],
    );
  }

  Widget buildBody() {
    return Builder(
      builder: (context) => NotificationListener<UserScrollNotification>(
        onNotification: logic.onUserScroll,
        child: EHWheelSpeedController(
          controller: state.scrollController,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
            controller: state.scrollController,
            scrollBehavior: UIConfig.scrollBehaviourWithScrollBarWithMouse,
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).top)),
              if (state.thumbnails.isNotEmpty) _buildThumbnails(),
              _buildLoadingThumbnailIndicator(),
            ],
          ).paddingOnly(left: 15, right: 15),
        ),
      ),
    );
  }

  Widget _buildThumbnails() {
    return SliverPadding(
      padding: const EdgeInsets.only(top: 16),
      sliver: GetBuilder<ThumbnailsPageLogic>(
        id: ThumbnailsPageLogic.thumbnailsId,
        builder: (_) {
          return SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == state.thumbnails.length - 1 && state.loadingState == LoadingState.idle) {
                  SchedulerBinding.instance.addPostFrameCallback((_) => logic.loadMoreThumbnails());
                }

                GalleryImage? downloadedImage = galleryDownloadService
                    .galleryDownloadInfos[logic.detailsPageState.galleryDetails!.galleryUrl.gid]?.imageAtSync(state.absoluteIndexOfThumbnails[index]);
                final bool isDark = IOS27Palette.isDark(context);

                return Column(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => logic.detailsPageLogic.goToReadPage(state.absoluteIndexOfThumbnails[index]),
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
                            builder: (_, constraints) {
                              return downloadedImage?.downloadStatus == DownloadStatus.downloaded
                                  ? EHImage(
                                      galleryImage: downloadedImage!,
                                      containerHeight: constraints.maxHeight,
                                      containerWidth: constraints.maxWidth,
                                      fit: BoxFit.contain,
                                      borderRadius: BorderRadius.circular(12),
                                      maxBytes: 128 * 1024,
                                    )
                                  : EHThumbnail(
                                      thumbnail: state.thumbnails[index],
                                      containerHeight: constraints.maxHeight,
                                      containerWidth: constraints.maxWidth,
                                      borderRadius: BorderRadius.circular(12),
                                    );
                            },
                          ),
                        ),
                      ),
                    ),
                    Text(
                      (state.absoluteIndexOfThumbnails[index] + 1).toString(),
                      style: TextStyle(
                        fontSize: 12,
                        color: IOS27Palette.secondaryLabel(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ).paddingOnly(top: 5),
                  ],
                );
              },
              childCount: state.thumbnails.length,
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
          );
        },
      ),
    );
  }

  Widget _buildLoadingThumbnailIndicator() {
    return SliverPadding(
      padding: const EdgeInsets.only(top: 12, bottom: 40),
      sliver: SliverToBoxAdapter(
        child: GetBuilder<ThumbnailsPageLogic>(
          id: ThumbnailsPageLogic.loadingStateId,
          builder: (_) => LoadingStateIndicator(
            loadingState: state.loadingState,
            errorTapCallback: logic.loadMoreThumbnails,
          ),
        ),
      ),
    );
  }
}

import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/mixin/scroll_status_listener.dart';
import 'package:jhentai/src/mixin/scroll_status_listener_state.dart';
import 'package:jhentai/src/mixin/window_widget_mixin.dart';
import 'package:jhentai/src/model/read_page_info.dart';
import 'package:jhentai/src/model/tap_zone_config.dart';
import 'package:jhentai/src/pages/read/layout/horizontal_list/horizontal_list_layout.dart';
import 'package:jhentai/src/pages/read/layout/horizontal_page/horizontal_page_layout.dart';
import 'package:jhentai/src/pages/read/read_page_logic.dart';
import 'package:jhentai/src/pages/read/read_page_state.dart';
import 'package:jhentai/src/service/super_resolution_service.dart';
import 'package:jhentai/src/widget/eh_mouse_button_listener.dart';
import 'package:jhentai/src/widget/tap_zone_guide_overlay.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:window_manager/window_manager.dart';

import '../../config/ui_config.dart';
import '../../service/gallery_download/gallery_download_service.dart';
import '../../setting/keyboard_shortcut_setting.dart';
import '../../setting/read_setting.dart';
import '../../utils/route_util.dart';
import '../../utils/screen_size_util.dart';
import '../../widget/eh_image.dart';
import '../../widget/eh_keyboard_listener.dart';
import '../../widget/eh_read_page_stack.dart';
import '../../widget/eh_thumbnail.dart';
import '../../widget/eh_wheel_speed_controller_for_read_page.dart';
import '../../widget/loading_state_indicator.dart';
import 'layout/horizontal_double_column/horizontal_double_column_layout.dart';
import 'layout/vertical_list/vertical_list_layout.dart';

/// Hosts the read page of one gallery, and replaces it with the one of another gallery when user switches to the previous or next
/// gallery, so that the route is kept and there is no page transition.
class ReadPage extends StatefulWidget {
  const ReadPage({super.key});

  @override
  State<ReadPage> createState() => _ReadPageHostState();
}

class _ReadPageHostState extends State<ReadPage> {
  /// Null while switching gallery
  ReadPageInfo? readPageInfo = Get.arguments;

  /// [ReadPageLogic] and layout logics are singletons, so dispose those of the old gallery in one frame, and create new ones in the
  /// next frame.
  void switchGallery(ReadPageInfo newReadPageInfo) {
    setState(() => readPageInfo = null);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => readPageInfo = newReadPageInfo);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (readPageInfo == null) {
      return const ColoredBox(color: Colors.black, child: SizedBox.expand());
    }

    return _ReadPageBody(key: ObjectKey(readPageInfo), readPageInfo: readPageInfo!, onSwitchGallery: switchGallery);
  }
}

class _ReadPageBody extends StatefulWidget {
  final ReadPageInfo readPageInfo;
  final ValueChanged<ReadPageInfo> onSwitchGallery;

  const _ReadPageBody({super.key, required this.readPageInfo, required this.onSwitchGallery});

  @override
  State<_ReadPageBody> createState() => _ReadPageBodyState();
}

class _ReadPageBodyState extends State<_ReadPageBody> with ScrollStatusListener, WindowListener, WindowWidgetMixin {
  late final ReadPageLogic logic;
  late final ReadPageState state;

  @override
  void initState() {
    logic = Get.put<ReadPageLogic>(ReadPageLogic(readPageInfo: widget.readPageInfo));
    logic.switchGalleryHandler = widget.onSwitchGallery;
    state = logic.state;

    super.initState();
  }

  @override
  void dispose() {
    /// Normally [ReadPageLogic] is deleted by GetX when the route is disposed. But the route is kept when switching gallery, delete
    /// it now to make room for the one of the new gallery.
    if (logic.isSwitchingGallery) {
      Get.delete<ReadPageLogic>(force: true);
    }

    super.dispose();
  }

  @override
  ScrollStatusListerState get scrollStatusListerState => state;

  @override
  Brightness? get titleBarBrightness => Brightness.dark;

  @override
  Color? get titleBarColor => Colors.black;

  @override
  double get fullScreenTopPadding => 0;

  @override
  Widget build(BuildContext context) {
    Widget child = AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        statusBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Obx(
        () => EHMouseButtonListener(
          mouseHandlers: keyboardShortcutSetting.buildMouseHandlerMap(
            onToNext: logic.toNext,
            onToPrev: logic.toPrev,
            onToLeft: logic.toLeft,
            onToRight: logic.toRight,
            onBack: backRoute,
            onToggleMenu: logic.toggleMenu,
            onToggleFirstPageAlone: logic.handleM,
            onToggleFullScreen: toggleFullScreen,
          ),
          child: EHKeyboardListener(
            focusNode: state.focusNode,
            keyHandlers: {
              LogicalKeyboardKey.escape: backRoute,
              ...keyboardShortcutSetting.buildHandlerMap(
                onToNext: logic.toNext,
                onToPrev: logic.toPrev,
                onToLeft: logic.toLeft,
                onToRight: logic.toRight,
                onBack: backRoute,
                onToggleMenu: logic.toggleMenu,
                onToggleFirstPageAlone: logic.handleM,
                onToggleFullScreen: toggleFullScreen,
              ),
            },
            child: DefaultTextStyle(
              style: DefaultTextStyle.of(context).style.copyWith(
                    color: UIConfig.readPageForeGroundColor,
                    fontSize: 12,
                    decoration: TextDecoration.none,
                  ),
              child: Container(
                color: Colors.black,
                child: Stack(
                  children: [
                    EHReadPageStack(
                      children: [
                        buildGestureRegion(),
                        buildLayout(),
                        GetBuilder<ReadPageLogic>(
                          id: logic.guideOverlayId,
                          builder: (_) => state.showTapZoneGuide
                              ? TapZoneGuideOverlay(onDismiss: logic.dismissTapZoneGuide)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                    buildRightBottomInfo(context),
                    buildSwitchGalleryHint(context),
                    buildTopMenu(context),
                    buildBottomMenu(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return GetBuilder<ReadPageLogic>(
      id: logic.pageId,
      builder: (_) {
        if (readSetting.enableImmersiveMode.isFalse) {
          return buildWindow(child: child);
        }
        return child;
      },
    );
  }

  @override
  Widget buildWindow({required Widget child}) {
    return GetPlatform.isWindows
        ? buildWindowsTitle(child)
        : GetPlatform.isLinux
            ? buildLinuxTitle(child)
            : GetPlatform.isMacOS
                ? buildMaxOSTitle(child)
                : child;
  }

  /// Main region to display images
  Widget buildLayout() {
    Widget child = GetBuilder<ReadPageLogic>(
      id: logic.layoutId,
      builder: (_) {
        return LayoutBuilder(
          builder: (context, constraints) {
            logic.clearImageContainerSized();
            state.displayRegionSize = Size(constraints.maxWidth, constraints.maxHeight);

            if (logic.effectiveReadDirection == ReadDirection.top2bottomList) {
              return VerticalListLayout();
            }
            if (logic.isInListReadDirection) {
              return HorizontalListLayout();
            }
            if (logic.isInDoubleColumnReadDirection) {
              return HorizontalDoubleColumnLayout();
            }
            return HorizontalPageLayout();
          },
        );
      },
    );

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        logic.handleScrollNotification(notification);
        return false;
      },
      child: wrapScrollListener(child),
    );
  }

  /// Tell user which gallery will be opened when turning page beyond the first or last page
  Widget buildSwitchGalleryHint(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: max(MediaQuery.of(context).viewPadding.bottom, UIConfig.readPageBottomSpacingHeight) + 56,
      child: IgnorePointer(
        child: GetBuilder<ReadPageLogic>(
          id: logic.switchGalleryHintId,
          builder: (_) {
            SwitchGalleryHint? hint = state.switchGalleryHint;

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: hint == null ? const SizedBox.shrink() : _buildSwitchGalleryHintCard(hint),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSwitchGalleryHintCard(SwitchGalleryHint hint) {
    String boundaryText = hint.next ? 'alreadyLastPage'.tr : 'alreadyFirstPage'.tr;
    String actionText = hint.gallery == null
        ? (hint.next ? 'noNextGallery'.tr : 'noPrevGallery'.tr)
        : (hint.next ? 'turnPageAgainToReadNextGallery'.tr : 'turnPageAgainToReadPrevGallery'.tr);

    return Center(
      key: ValueKey('${hint.next}::${hint.gallery?.title}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: LiquidGlassContainer(
          isDarkOverride: true,
          borderRadius: 20,
          blurSigma: 24,
          refraction: 12,
          chromatic: 1.4,
          tintOpacity: 0.60,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hint.gallery == null ? CupertinoIcons.nosign : (hint.next ? CupertinoIcons.forward_end : CupertinoIcons.backward_end),
                color: UIConfig.readPageForeGroundColor,
                size: 24,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$boundaryText · $actionText', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    if (hint.gallery != null)
                      Text(
                        hint.gallery!.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, height: 1.4, color: Colors.white.withValues(alpha: 0.80)),
                      ).marginOnly(top: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// right-bottom info
  Widget buildRightBottomInfo(BuildContext context) {
    final double bottomInset = max(MediaQuery.paddingOf(context).bottom, 10.0);
    final double rightInset = readSetting.enableImmersiveMode.isTrue ? 14.0 : max(14.0, MediaQuery.paddingOf(context).right + 10.0);

    return Positioned(
      bottom: bottomInset,
      right: rightInset,
      child: Obx(
        () {
          if (readSetting.showStatusInfo.isFalse) {
            return const SizedBox();
          }

          Widget child = DefaultTextStyle(
            style: DefaultTextStyle.of(context).style.copyWith(
                  color: Colors.white.withValues(alpha: 0.90),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E).withValues(alpha: 0.68),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 0.5,
                ),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildPageNoInfo(),
                  const SizedBox(width: 8),
                  _buildCurrentTime(),
                  if (!GetPlatform.isDesktop) ...[
                    const SizedBox(width: 8),
                    _buildBatteryLevel(),
                  ],
                ],
              ),
            ),
          );

          return GetBuilder<ReadPageLogic>(
            id: logic.rightBottomInfoId,
            builder: (_) => state.isMenuOpen ? child.fadeOut() : child.fadeIn(),
          );
        },
      ),
    );
  }

  Widget _buildPageNoInfo() {
    return GetBuilder<ReadPageLogic>(
      id: logic.pageNoId,
      builder: (_) => Text('${state.readPageInfo.currentImageIndex + 1}/${state.readPageInfo.pageCount}'),
    );
  }

  Widget _buildCurrentTime() {
    return GetBuilder<ReadPageLogic>(
      id: logic.currentTimeId,
      builder: (_) => Text(DateFormat('HH:mm').format(DateTime.now())),
    );
  }

  Widget _buildBatteryLevel() {
    return GetBuilder<ReadPageLogic>(
      id: logic.batteryId,
      builder: (_) => Text('${state.batteryLevel}%'),
    );
  }

  /// gesture for turn page and pop menu
  Widget buildGestureRegion() {
    return GetBuilder<ReadPageLogic>(
      id: logic.tapZoneId,
      builder: (_) {
        TapZoneConfig config = readSetting.tapZoneConfig;
        List<int> columnFlex = [
          config.leftColumnWidthRatio,
          config.middleColumnWidthRatio,
          config.rightColumnWidthRatio,
        ];
        List<int> rowFlex = [
          config.topRowHeightRatio,
          config.middleRowHeightRatio,
          config.bottomRowHeightRatio,
        ];
        Widget buildCell(int index) => Expanded(
              flex: columnFlex[index % 3],
              child: GestureDetector(
                onTap: () => logic.handleTapZone(index),
                behavior: HitTestBehavior.opaque,
              ),
            );

        return Column(
          children: [
            for (int row = 0; row < 3; row++)
              Expanded(
                flex: rowFlex[row],
                child: Row(
                  children: [
                    for (int col = 0; col < 3; col++) buildCell(row * 3 + col),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  /// top menu (floating iOS 27 Dark Liquid Glass bar)
  Widget buildTopMenu(BuildContext context) {
    return GetBuilder<ReadPageLogic>(
      id: logic.topMenuId,
      builder: (_) {
        final double topInset = context.mediaQuery.padding.top;
        final double topPadding = max(topInset, 10.0);
        final double menuHeight = 52 + topPadding;
        final Widget titleWidget = Text(
          state.readPageInfo.galleryTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: UIConfig.readPageButtonColor,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        );

        return AnimatedPositioned(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          top: state.isMenuOpen ? 0 : -menuHeight - 16,
          height: menuHeight,
          left: 0,
          right: 0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, topPadding, 12, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: LiquidGlassContainer(
                  isDarkOverride: true,
                  borderRadius: 24,
                  blurSigma: 24,
                  refraction: 12,
                  chromatic: 1.4,
                  tintOpacity: 0.56,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: Row(
                      children: [
                        const IconButton(
                          icon: Icon(CupertinoIcons.chevron_back, size: 22, color: UIConfig.readPageButtonColor),
                          onPressed: backRoute,
                        ),
                        Expanded(
                          child: GetPlatform.isDesktop
                              ? GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onPanStart: (_) => windowManager.startDragging(),
                                  onDoubleTap: toggleMaximize,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: titleWidget,
                                  ),
                                )
                              : titleWidget,
                        ),
                        if (GetPlatform.isDesktop &&
                            state.readPageInfo.gid != null &&
                            (state.readPageInfo.mode == ReadMode.downloaded || state.readPageInfo.mode == ReadMode.archive) &&
                            state.readPageInfo.useSuperResolution)
                          TextButton(
                            child: GetBuilder<SuperResolutionService>(
                              id: '${SuperResolutionService.superResolutionId}::${state.readPageInfo.gid}',
                              builder: (_) => Text(
                                'AI' + logic.getSuperResolutionProgress(),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: state.useSuperResolution ? UIConfig.readPageActiveButtonColor(context) : UIConfig.readPageButtonColor,
                                ),
                              ),
                            ),
                            onPressed: logic.handleTapSuperResolutionButton,
                          ),
                        Obx(() {
                          if (!logic.isInDoubleColumnReadDirection) {
                            return const SizedBox.shrink();
                          }
                          return IconButton(
                            icon: Icon(
                              CupertinoIcons.book,
                              size: 20,
                              color: state.displayFirstPageAlone ? UIConfig.readPageActiveButtonColor(context) : UIConfig.readPageButtonColor,
                            ),
                            onPressed: logic.toggleDisplayFirstPageAlone,
                          );
                        }),
                        GetBuilder<ReadPageLogic>(
                          id: logic.autoModeId,
                          builder: (_) => IconButton(
                            icon: Icon(
                              CupertinoIcons.clock,
                              size: 21,
                              color: state.autoMode ? UIConfig.readPageActiveButtonColor(context) : UIConfig.readPageButtonColor,
                            ),
                            onPressed: logic.toggleAutoMode,
                          ),
                        ),
                        if (readSetting.enableBottomMenu.isFalse)
                          IconButton(
                            icon: const Icon(CupertinoIcons.gear_solid, size: 21, color: UIConfig.readPageButtonColor),
                            onPressed: () => logic.openReadSetting(context),
                          ),
                        if (GetPlatform.isDesktop && readSetting.enableImmersiveMode.isTrue) ...[
                          Container(
                            width: 0.5,
                            height: 20,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          IconButton(
                            icon: const Icon(CupertinoIcons.arrow_up_left_arrow_down_right, size: 17, color: UIConfig.readPageButtonColor),
                            onPressed: toggleFullScreen,
                          ),
                          const IconButton(
                            icon: Icon(CupertinoIcons.xmark, size: 18, color: UIConfig.readPageButtonColor),
                            onPressed: backRoute,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// bottom menu (floating iOS 27 Dark Liquid Glass dock)
  Widget buildBottomMenu(BuildContext context) {
    return GetBuilder<ReadPageLogic>(
      id: logic.bottomMenuId,
      builder: (_) => Obx(
        () {
          final double bottomMargin = max(MediaQuery.of(context).viewPadding.bottom, 12.0) + 6;
          final double hiddenOffset = (readSetting.showThumbnails.isTrue ? -UIConfig.readPageBottomThumbnailsRegionHeight : 0) -
              UIConfig.readPageBottomSliderHeight -
              (readSetting.enableBottomMenu.isTrue ? UIConfig.readPageBottomActionHeight : 0) -
              bottomMargin -
              32;
          return AnimatedPositioned(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            bottom: state.isMenuOpen ? bottomMargin : hiddenOffset,
            left: 12,
            right: 12,
            child: SafeArea(
              top: false,
              bottom: false,
              left: readSetting.enableImmersiveMode.isFalse,
              right: readSetting.enableImmersiveMode.isFalse,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: LiquidGlassContainer(
                    isDarkOverride: true,
                    borderRadius: 26,
                    blurSigma: 26,
                    refraction: 14,
                    chromatic: 1.6,
                    tintOpacity: 0.58,
                    padding: const EdgeInsets.only(top: 6, bottom: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (readSetting.showThumbnails.isTrue) Offstage(offstage: !state.isMenuOpen, child: _buildThumbnails(context)),
                        _buildSlider(),
                        if (readSetting.enableBottomMenu.isTrue) _buildBottomAction(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildThumbnails(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: UIConfig.readPageBottomThumbnailsRegionHeight,
      child: Obx(
        () => EHWheelSpeedControllerForReadPage(
          scrollOffsetController: state.thumbnailsScrollOffsetController,
          stopScrollWhenCtrlPressed: false,
          child: ScrollablePositionedList.separated(
            scrollDirection: Axis.horizontal,
            reverse: logic.isInRight2LeftDirection,
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            minCacheExtent: 1 * fullScreenWidth,
            initialScrollIndex: state.readPageInfo.initialIndex,
            itemCount: state.readPageInfo.pageCount,
            itemScrollController: state.thumbnailsScrollController,
            itemPositionsListener: state.thumbnailPositionsListener,
            scrollOffsetController: state.thumbnailsScrollOffsetController,
            itemBuilder: (_, index) => GetBuilder<ReadPageLogic>(
              id: logic.thumbnailNoId,
              builder: (_) => GetBuilder<ReadPageLogic>(
                builder: (_) {
                  final bool isCurrent = state.readPageInfo.currentImageIndex == index;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 6),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: UIConfig.readPageThumbnailHeight,
                        width: UIConfig.readPageThumbnailWidth,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCurrent ? IOS27Palette.appleBlueDark : Colors.white.withValues(alpha: 0.10),
                            width: isCurrent ? 1.5 : 0.5,
                          ),
                        ),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => logic.jump2ImageIndex(index),
                          child: state.readPageInfo.mode == ReadMode.online
                              ? _buildThumbnailInOnlineMode(context, index)
                              : _buildThumbnailInLocalMode(context, index),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          constraints: const BoxConstraints(minWidth: 26),
                          decoration: BoxDecoration(
                            color: isCurrent ? IOS27Palette.appleBlueDark : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            (index + 1).toString(),
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.15,
                              fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                              color: isCurrent ? Colors.white : Colors.white.withValues(alpha: 0.72),
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                      const Expanded(child: SizedBox()),
                    ],
                  );
                },
              ),
            ),
            separatorBuilder: (_, __) => const SizedBox(width: 8),
          ),
        ).enableMouseDrag(withScrollBar: false),
      ),
    );
  }

  Widget _buildThumbnailInOnlineMode(BuildContext context, int index) {
    return GetBuilder<ReadPageLogic>(
      id: '${logic.onlineImageId}::$index',
      builder: (_) {
        if (state.thumbnails[index] == null) {
          if (state.parseImageHrefsStates[index] == LoadingState.idle) {
            logic.beginToParseImageHref(index);
          }

          return Center(child: UIConfig.loadingAnimation(context));
        }

        return LayoutBuilder(
          builder: (_, constraints) => EHThumbnail(
            thumbnail: state.thumbnails[index]!,
            containerHeight: constraints.maxHeight,
            containerWidth: constraints.maxWidth,
            borderRadius: BorderRadius.circular(8),
          ),
        );
      },
    );
  }

  Widget _buildThumbnailInLocalMode(BuildContext context, int index) {
    return GetBuilder<GalleryDownloadService>(
      id: '${galleryDownloadService.downloadImageId}::${state.readPageInfo.gid}::$index',
      builder: (_) {
        if (state.images[index]?.downloadStatus != DownloadStatus.downloaded) {
          return Center(child: UIConfig.loadingAnimation(context));
        }
        return LayoutBuilder(
          builder: (_, constraints) => EHImage(
            galleryImage: state.images[index]!,
            containerHeight: constraints.maxHeight,
            containerWidth: constraints.maxWidth,
            borderRadius: BorderRadius.circular(8),
            maxBytes: 1024 * 50,
            disableAnimation: true,
          ),
        );
      },
    );
  }

  Widget _buildSlider() {
    return GetBuilder<ReadPageLogic>(
      id: logic.sliderId,
      builder: (_) => SizedBox(
        height: UIConfig.readPageBottomSliderHeight,
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 42,
                child: Text(
                  logic.isInRight2LeftDirection ? state.readPageInfo.pageCount.toString() : (state.readPageInfo.currentImageIndex + 1).toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: ExcludeFocus(
                    child: Material(
                      color: Colors.transparent,
                      child: RotatedBox(
                        quarterTurns: logic.isInRight2LeftDirection ? 2 : 0,
                        child: CupertinoSlider(
                          min: 1,
                          max: max(1.0, state.readPageInfo.pageCount.toDouble()),
                          value: (state.readPageInfo.currentImageIndex + 1.0).clamp(1.0, max(1.0, state.readPageInfo.pageCount.toDouble())),
                          activeColor: IOS27Palette.appleBlueDark,
                          thumbColor: UIConfig.readPageForeGroundColor,
                          onChanged: logic.handleSlide,
                          onChangeEnd: logic.handleSlideEnd,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 42,
                child: Text(
                  logic.isInRight2LeftDirection ? (state.readPageInfo.currentImageIndex + 1).toString() : state.readPageInfo.pageCount.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomAction() {
    final ReadDirection effectiveDirection = logic.effectiveReadDirection;
    final ShapeBorder popupShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.12), width: 0.5),
    );
    final Color popupColor = const Color(0xFF242426).withValues(alpha: 0.96);

    return SizedBox(
      height: UIConfig.readPageBottomActionHeight,
      width: double.infinity,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Material(
            color: Colors.transparent,
            child: PopupMenuButton<ReadDirection>(
              initialValue: effectiveDirection,
              shape: popupShape,
              color: popupColor,
              icon: const Icon(CupertinoIcons.arrow_up_arrow_down, size: 20, color: UIConfig.readPageButtonColor),
              itemBuilder: (_) => ReadDirection.values
                  .map(
                    (e) => PopupMenuItem<ReadDirection>(
                      value: e,
                      child: Text(e.name.tr, style: const TextStyle(color: Colors.white)),
                    ),
                  )
                  .toList(),
              onSelected: (ReadDirection value) => logic.saveReadDirection(value),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: PopupMenuButton<DeviceDirection>(
              initialValue: readSetting.deviceDirection.value,
              shape: popupShape,
              color: popupColor,
              icon: const Icon(CupertinoIcons.device_phone_portrait, size: 20, color: UIConfig.readPageButtonColor),
              itemBuilder: (_) => DeviceDirection.values
                  .map(
                    (e) => PopupMenuItem<DeviceDirection>(
                      value: e,
                      child: Text(e.name.tr, style: const TextStyle(color: Colors.white)),
                    ),
                  )
                  .toList(),
              onSelected: (DeviceDirection value) {
                readSetting.saveDeviceDirection(value);
                logic.onEffectiveSettingChanged();
              },
            ),
          ),
          Material(
            color: Colors.transparent,
            child: IconButton(
              icon: const Icon(CupertinoIcons.gear_solid, size: 21, color: UIConfig.readPageButtonColor),
              onPressed: () => logic.openReadSetting(context),
            ),
          ),
        ],
      ),
    );
  }
}

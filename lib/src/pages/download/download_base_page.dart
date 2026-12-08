import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/enum/config_enum.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/pages/download/grid/local/local_gallery_grid_page.dart';
import 'package:jhentai/src/pages/layout/mobile_v2/notification/tap_menu_button_notification.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/service/local_config_service.dart';
import 'package:jhentai/src/setting/preference_setting.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:simple_animations/animation_controller_extension/animation_controller_extension.dart';
import 'package:simple_animations/animation_mixin/animation_mixin.dart';
import '../../config/ui_config.dart';
import 'grid/archive/archive_grid_download_page.dart';
import 'grid/gallery/gallery_grid_download_page.dart';
import 'list/archive/archive_list_download_page.dart';
import 'list/gallery/gallery_list_download_page.dart';
import 'list/local/local_gallery_list_page.dart';

class DownloadPage extends StatefulWidget {
  const DownloadPage({Key? key}) : super(key: key);

  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  DownloadPageGalleryType galleryType = preferenceSetting.defaultDownloadTab.value;
  DownloadPageBodyType bodyType = GetPlatform.isMobile ? DownloadPageBodyType.list : DownloadPageBodyType.grid;
  Completer<void> bodyTypeCompleter = Completer<void>();

  @override
  void initState() {
    super.initState();

    localConfigService.read(configKey: ConfigEnum.downloadPageBodyType).then((bodyTypeString) {
      if (bodyTypeString != null) {
        bodyType = DownloadPageBodyType.values[int.tryParse(bodyTypeString) ?? 0];
      }
    }).whenComplete(() {
      bodyTypeCompleter.complete();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: IOS27Palette.groupedBackground(context),
      child: NotificationListener<DownloadPageBodyTypeChangeNotification>(
        onNotification: (DownloadPageBodyTypeChangeNotification notification) {
          setState(() {
            galleryType = notification.galleryType ?? galleryType;
            bodyType = notification.bodyType ?? bodyType;
          });
          localConfigService.write(configKey: ConfigEnum.downloadPageBodyType, value: (notification.bodyType ?? bodyType).index.toString());
          return true;
        },
        child: FutureBuilder(
          future: bodyTypeCompleter.future,
          builder: (_, __) => !bodyTypeCompleter.isCompleted
              ? const Center()
              : galleryType == DownloadPageGalleryType.download
                  ? bodyType == DownloadPageBodyType.list
                      ? GalleryListDownloadPage(key: const PageStorageKey('GalleryListDownloadBody'))
                      : GalleryGridDownloadPage(key: const PageStorageKey('GalleryGridDownloadBody'))
                  : galleryType == DownloadPageGalleryType.archive
                      ? bodyType == DownloadPageBodyType.list
                          ? ArchiveListDownloadPage(key: const PageStorageKey('ArchiveListDownloadBody'))
                          : ArchiveGridDownloadPage(key: const PageStorageKey('ArchiveGridDownloadBody'))
                      : bodyType == DownloadPageBodyType.list
                          ? LocalGalleryListPage(key: const PageStorageKey('LocalGalleryListBody'))
                          : LocalGalleryGridPage(key: const PageStorageKey('LocalGalleryGridBody')),
        ),
      ),
    ).enableMouseDrag();
  }
}

enum DownloadPageGalleryType { download, archive, local }

enum DownloadPageBodyType { list, grid }

class DownloadPageBodyTypeChangeNotification extends Notification {
  DownloadPageGalleryType? galleryType;
  DownloadPageBodyType? bodyType;

  DownloadPageBodyTypeChangeNotification({this.galleryType, this.bodyType});
}

/// Shared translucent iOS 27 Liquid Glass AppBar for all Download sub-pages.
AppBar buildDownloadGlassAppBar(
  BuildContext context, {
  Widget? leading,
  required Widget title,
  List<Widget> actions = const [],
  bool automaticallyImplyLeading = false,
}) {
  final bool isDark = IOS27Palette.isDark(context);
  return AppBar(
    automaticallyImplyLeading: automaticallyImplyLeading,
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
    toolbarHeight: 52,
    centerTitle: true,
    titleSpacing: 0,
    leadingWidth: leading != null ? 58 : null,
    leading: leading != null ? Center(child: leading) : null,
    title: title,
    flexibleSpace: ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(
            color: IOS27Palette.groupedBackground(context).withValues(alpha: isDark ? 0.50 : 0.65),
            border: Border(
              bottom: BorderSide(
                color: IOS27Palette.separator(context).withValues(alpha: 0.28),
                width: 0.5,
              ),
            ),
          ),
        ),
      ),
    ),
    actions: [
      for (int i = 0; i < actions.length; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Center(child: actions[i]),
      ],
      const SizedBox(width: 10),
    ],
  );
}

/// Leading circular Liquid Glass back/sidebar button for Mobile V2 layout.
Widget? buildDownloadLeadingButton(BuildContext context) {
  if (!styleSetting.isInV2Layout) {
    return null;
  }
  final bool atTop = isRouteAtTop(Routes.download);
  return LiquidGlassIconButton(
    size: 36,
    icon: Icon(
      atTop ? CupertinoIcons.chevron_back : CupertinoIcons.sidebar_left,
      size: atTop ? 19 : 18,
    ),
    onPressed: () {
      if (atTop) {
        backRoute(currentRoute: Routes.download);
      } else {
        TapMenuButtonNotification().dispatch(context);
      }
    },
  );
}

/// Circular Liquid Glass ellipsis menu button with iOS 27 pull-down menu styling.
Widget buildDownloadGlassPopupMenu<T>(
  BuildContext context, {
  required PopupMenuItemBuilder<T> itemBuilder,
  required PopupMenuItemSelected<T> onSelected,
}) {
  return PopupMenuButton<T>(
    tooltip: '',
    elevation: 14,
    offset: const Offset(0, 44),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: IOS27Palette.separator(context).withValues(alpha: 0.35),
        width: 0.5,
      ),
    ),
    color: IOS27Palette.elevatedSurface(context).withValues(alpha: 0.96),
    onSelected: (value) {
      HapticFeedback.selectionClick();
      onSelected(value);
    },
    itemBuilder: itemBuilder,
    child: LiquidGlassContainer(
      width: 36,
      height: 36,
      borderRadius: 18,
      blurSigma: 18,
      refraction: 10,
      chromatic: 1.2,
      alignment: Alignment.center,
      child: Icon(
        CupertinoIcons.ellipsis,
        size: 19,
        color: IOS27Palette.label(context),
      ),
    ),
  );
}

PopupMenuItem<T> buildDownloadPopupMenuItem<T>(
  BuildContext context, {
  required T value,
  required IconData icon,
  required String label,
  Color? color,
}) {
  return PopupMenuItem<T>(
    value: value,
    height: 42,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color ?? Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: color ?? IOS27Palette.label(context),
          ),
        ),
      ],
    ),
  );
}

/// Shared iOS 27 concentric card decoration for download list & grid cards.
BoxDecoration buildDownloadCardDecoration(
  BuildContext context, {
  bool selected = false,
  double borderRadius = IOS27Palette.cardRadius,
}) {
  final bool isDark = IOS27Palette.isDark(context);
  final Color accent = Theme.of(context).colorScheme.primary;
  return BoxDecoration(
    color: selected ? accent.withValues(alpha: 0.18) : IOS27Palette.cardSurface(context),
    borderRadius: BorderRadius.circular(borderRadius),
    border: Border.all(
      color: selected
          ? accent.withValues(alpha: 0.78)
          : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.045)),
      width: selected ? 1.2 : 0.5,
    ),
    boxShadow: isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              spreadRadius: -2,
              offset: const Offset(0, 4),
            ),
          ],
  );
}

/// Shared iOS 27 rounded capsule group header card for list download pages.
Widget buildDownloadGroupCapsule(
  BuildContext context, {
  required IconData icon,
  required String title,
  int? count,
  Widget? trailing,
}) {
  final bool isDark = IOS27Palette.isDark(context);
  final Color accent = Theme.of(context).colorScheme.primary;
  return Container(
    height: 50,
    padding: const EdgeInsets.only(left: 10, right: 14),
    decoration: BoxDecoration(
      color: IOS27Palette.cardSurface(context),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(
        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.045),
        width: 0.5,
      ),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 12,
                spreadRadius: -2,
                offset: const Offset(0, 3),
              ),
            ],
    ),
    child: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 17, color: accent),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.25,
              color: IOS27Palette.label(context),
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              color: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.75 : 0.8),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              count.toString(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: IOS27Palette.secondaryLabel(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    ),
  );
}

/// Shared compact iOS 27 pill badge (Original / AI / Bot / Priority).
Widget buildDownloadMicroBadge(
  BuildContext context, {
  Widget? child,
  String? label,
  Color? color,
  bool strikeThrough = false,
  EdgeInsetsGeometry margin = EdgeInsets.zero,
}) {
  final bool isDark = IOS27Palette.isDark(context);
  final Color tint = color ?? Theme.of(context).colorScheme.primary;
  return Container(
    margin: margin,
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
    decoration: BoxDecoration(
      color: tint.withValues(alpha: isDark ? 0.20 : 0.11),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: tint.withValues(alpha: 0.35), width: 0.5),
    ),
    child: child ??
        Text(
          label ?? '',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: tint,
            height: 1.15,
            decoration: strikeThrough ? TextDecoration.lineThrough : null,
          ),
        ),
  );
}

/// Shared selection checkmark badge for list & grid download items.
Widget buildDownloadSelectedBadge(BuildContext context) {
  final Color accent = Theme.of(context).colorScheme.primary;
  return Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: accent,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 1.8),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.28),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: const Icon(CupertinoIcons.checkmark_alt, size: 14, color: Colors.white),
  );
}

class DownloadPageSegmentControl extends StatelessWidget {
  final DownloadPageGalleryType galleryType;

  const DownloadPageSegmentControl({Key? key, required this.galleryType}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: CupertinoSlidingSegmentedControl<DownloadPageGalleryType>(
        groupValue: galleryType,
        backgroundColor: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.065),
        thumbColor: isDark ? const Color(0xFF3A3A3E) : Colors.white,
        padding: const EdgeInsets.all(3),
        children: {
          DownloadPageGalleryType.download: _buildSegmentLabel(context, 'download'.tr, galleryType == DownloadPageGalleryType.download),
          DownloadPageGalleryType.archive: _buildSegmentLabel(context, 'archive'.tr, galleryType == DownloadPageGalleryType.archive),
          DownloadPageGalleryType.local: _buildSegmentLabel(context, 'local'.tr, galleryType == DownloadPageGalleryType.local),
        },
        onValueChanged: (value) {
          if (value == null) {
            return;
          }
          HapticFeedback.selectionClick();
          DownloadPageBodyTypeChangeNotification(galleryType: value).dispatch(context);
        },
      ),
    );
  }

  Widget _buildSegmentLabel(BuildContext context, String label, bool selected) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: UIConfig.downloadPageSegmentedControlWidth),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: UIConfig.downloadPageSegmentedTextSize,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              letterSpacing: -0.2,
              color: selected ? IOS27Palette.label(context) : IOS27Palette.secondaryLabel(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class GroupOpenIndicator extends StatefulWidget {
  final bool isOpen;

  const GroupOpenIndicator({Key? key, required this.isOpen}) : super(key: key);

  @override
  State<GroupOpenIndicator> createState() => _GroupOpenIndicatorState();
}

class _GroupOpenIndicatorState extends State<GroupOpenIndicator> with AnimationMixin {
  bool isOpen = false;
  late Animation<double> animation = Tween<double>(begin: 0.0, end: -0.25).animate(
    CurvedAnimation(parent: controller, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();

    isOpen = widget.isOpen;
    if (isOpen) {
      controller.forward(from: 1);
    }
  }

  @override
  void didUpdateWidget(covariant GroupOpenIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isOpen == widget.isOpen) {
      return;
    }

    isOpen = widget.isOpen;
    if (isOpen) {
      controller.play(duration: const Duration(milliseconds: 180));
    } else {
      controller.playReverse(duration: const Duration(milliseconds: 180));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: animation,
      child: Icon(
        CupertinoIcons.chevron_left,
        size: 16,
        color: IOS27Palette.secondaryLabel(context),
      ),
    );
  }
}

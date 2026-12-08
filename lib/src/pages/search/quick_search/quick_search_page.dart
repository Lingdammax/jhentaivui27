import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/model/search_config.dart';
import 'package:jhentai/src/service/quick_search_service.dart';
import 'package:jhentai/src/utils/search_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

class QuickSearchPage extends StatelessWidget {
  final bool automaticallyImplyLeading;
  final ScrollController? scrollController;

  const QuickSearchPage({Key? key, this.automaticallyImplyLeading = false, this.scrollController}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isStandalone = automaticallyImplyLeading;

    return Scaffold(
      extendBodyBehindAppBar: isStandalone,
      backgroundColor: isStandalone ? IOS27Palette.groupedBackground(context) : Colors.transparent,
      appBar: isStandalone ? _buildStandaloneAppBar(context) : _buildDrawerAppBar(context),
      body: Builder(
        builder: (bodyContext) {
          final double topInset = isStandalone ? MediaQuery.paddingOf(bodyContext).top : 0;

          return GetBuilder<QuickSearchService>(
            builder: (_) {
              final List<MapEntry<String, SearchConfig>> entries = quickSearchService.quickSearchConfigs.entries.toList();

              if (entries.isEmpty) {
                return _buildEmptyState(bodyContext, topInset);
              }

              return ReorderableListView.builder(
                scrollController: scrollController,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                itemCount: entries.length,
                onReorderItem: quickSearchService.reOrderQuickSearch,
                padding: EdgeInsets.fromLTRB(
                  isStandalone ? 16 : 12,
                  isStandalone ? topInset + 12 : 10,
                  isStandalone ? 16 : 12,
                  120,
                ),
                proxyDecorator: (Widget child, int index, Animation<double> animation) {
                  return Material(
                    color: Colors.transparent,
                    elevation: 0,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 1.0, end: 1.02).animate(
                        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
                      ),
                      child: child,
                    ),
                  );
                },
                itemBuilder: (_, int index) => _QuickSearchCardTile(
                  key: Key(entries[index].key),
                  entry: entries[index],
                  isStandalone: isStandalone,
                  onTap: () => newSearch(rewriteSearchConfig: entries[index].value, forceNewRoute: true),
                  onEdit: () => quickSearchService.handleUpdateQuickSearch(entries[index]),
                ),
              ).enableMouseDrag();
            },
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildStandaloneAppBar(BuildContext context) {
    return LiquidGlassAppBar(
      automaticallyImplyLeading: true,
      title: Text('quickSearch'.tr),
      actions: const [
        LiquidGlassIconButton(
          size: 36,
          icon: Icon(CupertinoIcons.add, size: 19),
          onPressed: handleAddQuickSearch,
        ),
      ],
    );
  }

  PreferredSizeWidget _buildDrawerAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 52,
      centerTitle: true,
      automaticallyImplyLeading: false,
      title: Text(
        'quickSearch'.tr,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.35,
          color: IOS27Palette.label(context),
        ),
      ),
      actions: const [
        Center(
          child: LiquidGlassIconButton(
            size: 34,
            icon: Icon(CupertinoIcons.add, size: 18),
            onPressed: handleAddQuickSearch,
          ),
        ),
        SizedBox(width: 12),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Divider(
          height: 0.5,
          thickness: 0.5,
          indent: 14,
          endIndent: 14,
          color: IOS27Palette.separator(context).withValues(alpha: 0.32),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, double topInset) {
    return Padding(
      padding: EdgeInsets.only(top: topInset, bottom: 48, left: 24, right: 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.bookmark,
              size: 40,
              color: IOS27Palette.tertiaryLabel(context),
            ),
            const SizedBox(height: 12),
            Text(
              'quickSearch'.tr,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: IOS27Palette.secondaryLabel(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickSearchCardTile extends StatefulWidget {
  final MapEntry<String, SearchConfig> entry;
  final bool isStandalone;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const _QuickSearchCardTile({
    super.key,
    required this.entry,
    required this.isStandalone,
    required this.onTap,
    required this.onEdit,
  });

  @override
  State<_QuickSearchCardTile> createState() => _QuickSearchCardTileState();
}

class _QuickSearchCardTileState extends State<_QuickSearchCardTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final String summary = widget.entry.value.computeFullKeywords().trim();
    final bool showSubtitle = summary.isNotEmpty && summary != widget.entry.key;

    final Color cardColor = widget.isStandalone
        ? IOS27Palette.cardSurface(context)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.72));

    final Color effectiveColor = _pressed
        ? (isDark ? Colors.white.withValues(alpha: 0.14) : Colors.black.withValues(alpha: 0.05))
        : cardColor;

    Widget card = Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) {
            setState(() => _pressed = false);
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: EdgeInsets.fromLTRB(12, 10, GetPlatform.isDesktop ? 36 : 10, 10),
            decoration: BoxDecoration(
              color: effectiveColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: widget.isStandalone ? 0.08 : 0.12)
                    : Colors.black.withValues(alpha: 0.05),
                width: 0.5,
              ),
              boxShadow: widget.isStandalone && !isDark
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                IOS27IconBadge(
                  icon: widget.entry.value.searchType == SearchType.favorite
                      ? CupertinoIcons.heart_fill
                      : widget.entry.value.searchType == SearchType.watched
                          ? CupertinoIcons.eye_fill
                          : CupertinoIcons.bookmark_fill,
                  color: widget.entry.value.searchType == SearchType.favorite
                      ? IOS27Palette.applePink
                      : widget.entry.value.searchType == SearchType.watched
                          ? IOS27Palette.appleIndigo
                          : accent,
                  size: 28,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.entry.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: IOS27Palette.label(context),
                        ),
                      ),
                      if (showSubtitle) ...[
                        const SizedBox(height: 2),
                        Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: IOS27Palette.secondaryLabel(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                LiquidGlassIconButton(
                  size: 32,
                  icon: Icon(
                    CupertinoIcons.slider_horizontal_3,
                    size: 15,
                    color: IOS27Palette.secondaryLabel(context),
                  ),
                  onPressed: widget.onEdit,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.isStandalone) {
      card = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: card,
        ),
      );
    }

    return card;
  }
}

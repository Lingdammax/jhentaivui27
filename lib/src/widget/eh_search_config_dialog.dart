import 'dart:ui';

import 'package:animate_do/animate_do.dart';
import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/model/search_config.dart';
import 'package:jhentai/src/pages/search/mixin/search_page_mixin.dart';
import 'package:jhentai/src/service/quick_search_service.dart';
import 'package:jhentai/src/service/tag_translation_service.dart';
import 'package:jhentai/src/setting/favorite_setting.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/eh_alert_dialog.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:throttling/throttling.dart';

import '../config/ui_config.dart';
import '../consts/locale_consts.dart';
import '../database/database.dart';
import '../model/eh_raw_tag.dart';
import '../network/eh_request.dart';
import '../service/log.dart';
import '../utils/eh_spider_parser.dart';

enum EHSearchConfigDialogType { update, add, filter }

class EHSearchConfigDialog extends StatefulWidget {
  final EHSearchConfigDialogType type;
  final String? quickSearchName;
  final SearchConfig? searchConfig;

  const EHSearchConfigDialog({Key? key, required this.type, this.quickSearchName, this.searchConfig}) : super(key: key);

  @override
  _EHSearchConfigDialogState createState() => _EHSearchConfigDialogState();
}

class _EHSearchConfigDialogState extends State<EHSearchConfigDialog> {
  String? quickSearchName;
  late SearchConfig searchConfig;

  final ScrollController _bodyScrollController = ScrollController();
  final ScrollController _suggestionScrollController = ScrollController();

  late final TextEditingController _nameController;
  late final TextEditingController _keywordController;
  late final TextEditingController _pageAtLeastController;
  late final TextEditingController _pageAtMostController;

  bool _isShowingSuggestions = false;
  List<TagAutoCompletionMatch> suggestions = [];
  Debouncing debouncing = Debouncing(duration: const Duration(milliseconds: 300));

  LayerLink layerLink = LayerLink();
  OverlayEntry? overlayEntry;
  FocusNode focusNode = FocusNode();
  bool isDoubleBackspace = false;

  @override
  void initState() {
    super.initState();

    if (widget.searchConfig == null) {
      searchConfig = SearchConfig();
    } else {
      searchConfig = widget.searchConfig!.copyWith();
    }

    quickSearchName = widget.quickSearchName;

    _nameController = TextEditingController(text: quickSearchName ?? '');
    _keywordController = TextEditingController(text: searchConfig.keyword ?? '');
    _pageAtLeastController = TextEditingController(text: searchConfig.pageAtLeast?.toString() ?? '');
    _pageAtMostController = TextEditingController(text: searchConfig.pageAtMost?.toString() ?? '');
  }

  @override
  void dispose() {
    _bodyScrollController.dispose();
    _suggestionScrollController.dispose();
    _nameController.dispose();
    _keywordController.dispose();
    _pageAtLeastController.dispose();
    _pageAtMostController.dispose();
    debouncing.close();
    overlayEntry?.remove();
    overlayEntry?.dispose();
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: searchConfig.searchType == SearchType.favorite ? 500 : 620,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.52 : 0.16),
                blurRadius: 32,
                spreadRadius: -4,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: Container(
                decoration: BoxDecoration(
                  color: IOS27Palette.groupedBackground(context).withValues(alpha: isDark ? 0.90 : 0.94),
                  borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.15)
                        : Colors.black.withValues(alpha: 0.08),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    buildHeader(),
                    Expanded(child: buildBody()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ).enableMouseDrag(withScrollBar: false);
  }

  Widget buildHeader() {
    final Color accent = Theme.of(context).colorScheme.primary;
    final String title = () {
      switch (widget.type) {
        case EHSearchConfigDialogType.update:
          return 'updateQuickSearch'.tr;
        case EHSearchConfigDialogType.add:
          return 'addQuickSearch'.tr;
        case EHSearchConfigDialogType.filter:
          return 'filter'.tr;
      }
    }();

    Widget leadingAction;
    if (widget.type == EHSearchConfigDialogType.update) {
      leadingAction = LiquidGlassIconButton(
        size: 34,
        icon: Icon(CupertinoIcons.trash, size: 17, color: IOS27Palette.appleRed(context)),
        onPressed: _handleDeleteConfig,
      );
    } else if (widget.type == EHSearchConfigDialogType.filter) {
      leadingAction = LiquidGlassIconButton(
        size: 34,
        icon: const Icon(CupertinoIcons.arrow_counterclockwise, size: 17),
        onPressed: _resetAllConfig,
      );
    } else {
      leadingAction = const LiquidGlassIconButton(
        size: 34,
        icon: Icon(CupertinoIcons.xmark, size: 17),
        onPressed: backRoute,
      );
    }

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: IOS27Palette.separator(context).withValues(alpha: 0.30),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          leadingAction,
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.35,
                color: IOS27Palette.label(context),
              ),
            ),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                checkAndBack();
              },
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.30),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(CupertinoIcons.checkmark, size: 17, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBody() {
    return EHWheelSpeedController(
      controller: _bodyScrollController,
      child: ListView(
        controller: _bodyScrollController,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        scrollCacheExtent: const ScrollCacheExtent.pixels(3000),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        children: [
          if (widget.type != EHSearchConfigDialogType.filter) ...[
            _buildSearchConfigName(),
            const SizedBox(height: 12),
          ],
          if (widget.type == EHSearchConfigDialogType.add) ...[
            _buildSearchTypeSelector(),
            const SizedBox(height: 14),
          ],
          if (searchConfig.searchType == SearchType.favorite)
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFavoriteTags(),
                const SizedBox(height: 14),
                _buildKeywordTextField(),
                const SizedBox(height: 10),
                _buildFavoriteHint(),
              ],
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCategoryTags(),
                const SizedBox(height: 14),
                _buildKeywordTextField(),
                const SizedBox(height: 14),
                IOS27GroupedSection(
                  margin: EdgeInsets.zero,
                  children: [
                    _buildLanguageSelector(),
                    _buildSearchExpungedGalleriesSwitch(),
                    _buildOnlySearchGalleriesWithTorrentsSwitch(),
                    _buildPageRangeSelector(),
                    _buildRatingSelector(),
                  ],
                ),
                const SizedBox(height: 12),
                IOS27GroupedSection(
                  margin: EdgeInsets.zero,
                  children: [
                    _buildDisableFilterForLanguageSwitch(),
                    _buildDisableFilterForUploaderSwitch(),
                    _buildDisableFilterForTagsSwitch(),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSearchConfigName() {
    final bool isDark = IOS27Palette.isDark(context);

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: IOS27Palette.cardSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.bookmark, size: 17, color: IOS27Palette.secondaryLabel(context)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _nameController,
              style: TextStyle(fontSize: 14.5, color: IOS27Palette.label(context)),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'quickSearchName'.tr,
                hintStyle: TextStyle(fontSize: 14, color: IOS27Palette.tertiaryLabel(context)),
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (title) => quickSearchName = title,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchTypeSelector() {
    final bool isDark = IOS27Palette.isDark(context);

    return CupertinoSlidingSegmentedControl<SearchType>(
      groupValue: searchConfig.searchType,
      backgroundColor: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.85 : 0.78),
      thumbColor: isDark ? const Color(0xFF3A3A3C) : IOS27Palette.lightCardSurface,
      padding: const EdgeInsets.all(3),
      children: {
        SearchType.gallery: _buildSegmentItem('gallery'.tr, searchConfig.searchType == SearchType.gallery),
        SearchType.favorite: _buildSegmentItem('favorite'.tr, searchConfig.searchType == SearchType.favorite),
        SearchType.watched: _buildSegmentItem('watched'.tr, searchConfig.searchType == SearchType.watched),
      },
      onValueChanged: (type) {
        if (type == null) {
          return;
        }
        HapticFeedback.selectionClick();
        setState(() => searchConfig.searchType = type);
      },
    );
  }

  Widget _buildSegmentItem(String text, bool selected) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? IOS27Palette.label(context) : IOS27Palette.secondaryLabel(context),
        ),
      ),
    );
  }

  Widget _buildFavoriteTags() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [0, 2, 4, 6, 8]
          .map(
            (tagIndex) => Padding(
              padding: EdgeInsets.only(top: tagIndex == 0 ? 0 : 7),
              child: Row(
                children: [
                  Expanded(
                    child: _buildCategoryPill(
                      label: favoriteSetting.favoriteTagNames[tagIndex],
                      enabled: (searchConfig.searchFavoriteCategoryIndex ?? tagIndex) == tagIndex,
                      color: UIConfig.favoriteTagColor[tagIndex],
                      onTap: () => setState(() {
                        if (searchConfig.searchFavoriteCategoryIndex == tagIndex) {
                          searchConfig.searchFavoriteCategoryIndex = null;
                        } else {
                          searchConfig.searchFavoriteCategoryIndex = tagIndex;
                        }
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildCategoryPill(
                      label: favoriteSetting.favoriteTagNames[tagIndex + 1],
                      enabled: (searchConfig.searchFavoriteCategoryIndex ?? tagIndex + 1) == tagIndex + 1,
                      color: UIConfig.favoriteTagColor[tagIndex + 1],
                      onTap: () => setState(() {
                        if (searchConfig.searchFavoriteCategoryIndex == tagIndex + 1) {
                          searchConfig.searchFavoriteCategoryIndex = null;
                        } else {
                          searchConfig.searchFavoriteCategoryIndex = tagIndex + 1;
                        }
                      }),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildKeywordTextField() {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final List<TagData> selectedTags = searchConfig.tags ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        CompositedTransformTarget(
          link: layerLink,
          child: KeyboardListener(
            focusNode: focusNode,
            onKeyEvent: _handleDeleteTag,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : const Color(0xFF767680).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.05),
                  width: 0.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(CupertinoIcons.search, size: 16, color: IOS27Palette.secondaryLabel(context)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _keywordController,
                      style: TextStyle(fontSize: 14, color: IOS27Palette.label(context)),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: selectedTags.isEmpty ? 'keyword'.tr : 'backspace2DeleteTag'.tr,
                        hintStyle: TextStyle(fontSize: 13.5, color: IOS27Palette.tertiaryLabel(context)),
                        contentPadding: EdgeInsets.zero,
                      ),
                      onTap: hideSuggestions,
                      onChanged: (keyword) {
                        searchConfig.keyword = keyword;
                        waitAndSearchTags(keyword);
                      },
                      onSubmitted: (keyword) {
                        searchConfig.keyword = '';
                        _keywordController.clear();
                        hideSuggestions();

                        if (keyword.isEmpty) {
                          return;
                        }

                        /// simulate a TagData
                        addSearchTag(TagData(namespace: '', key: keyword));
                      },
                    ),
                  ),
                  if ((searchConfig.keyword ?? '').isNotEmpty)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          searchConfig.keyword = '';
                          _keywordController.clear();
                          hideSuggestions();
                          setState(() {});
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 16,
                            color: IOS27Palette.tertiaryLabel(context),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (selectedTags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: selectedTags.map((tag) {
              final String label = tag.tagName != null
                  ? '${tag.translatedNamespace ?? tag.namespace}:${tag.tagName}'
                  : (tag.namespace.isEmpty ? tag.key : '${tag.namespace}:${tag.key}');
              return Container(
                padding: const EdgeInsets.fromLTRB(9, 4, 6, 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.35 : 0.20),
                    width: 0.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => searchConfig.tags?.remove(tag));
                        },
                        child: Icon(CupertinoIcons.xmark, size: 12, color: accent),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildFavoriteHint() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'favoriteHint'.tr,
        style: TextStyle(
          fontSize: 12,
          height: 1.5,
          color: IOS27Palette.secondaryLabel(context),
        ),
      ),
    );
  }

  OverlayEntry _buildSuggestions(String keyword) {
    final double dropdownWidth = layerLink.leaderSize?.width ?? 320;

    return OverlayEntry(
      builder: (BuildContext overlayContext) {
        final bool isDark = IOS27Palette.isDark(overlayContext);
        return UnconstrainedBox(
          child: CompositedTransformFollower(
            link: layerLink,
            offset: const Offset(0, 6),
            targetAnchor: Alignment.bottomLeft,
            followerAnchor: Alignment.topLeft,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: dropdownWidth,
                constraints: const BoxConstraints(maxHeight: 180),
                decoration: BoxDecoration(
                  color: IOS27Palette.elevatedSurface(overlayContext).withValues(alpha: 0.98),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.black.withValues(alpha: 0.08),
                    width: 0.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SearchSuggestionList(
                    scrollController: _suggestionScrollController,
                    currentKeyword: keyword,
                    suggestions: suggestions,
                    onTapSuggestion: (TagData tagData) {
                      hideSuggestions();
                      searchConfig.keyword = '';
                      _keywordController.clear();
                      addSearchTag(tagData);
                    },
                  ),
                ),
              ).fadeIn(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoryTags() {
    final List<({String name, bool enabled, VoidCallback toggle, VoidCallback solo})> items = [
      (
        name: 'Doujinshi',
        enabled: searchConfig.includeDoujinshi,
        toggle: () => setState(() => searchConfig.includeDoujinshi = !searchConfig.includeDoujinshi),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeDoujinshi = true;
            }),
      ),
      (
        name: 'Manga',
        enabled: searchConfig.includeManga,
        toggle: () => setState(() => searchConfig.includeManga = !searchConfig.includeManga),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeManga = true;
            }),
      ),
      (
        name: 'Image Set',
        enabled: searchConfig.includeImageSet,
        toggle: () => setState(() => searchConfig.includeImageSet = !searchConfig.includeImageSet),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeImageSet = true;
            }),
      ),
      (
        name: 'Game CG',
        enabled: searchConfig.includeGameCg,
        toggle: () => setState(() => searchConfig.includeGameCg = !searchConfig.includeGameCg),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeGameCg = true;
            }),
      ),
      (
        name: 'Artist CG',
        enabled: searchConfig.includeArtistCG,
        toggle: () => setState(() => searchConfig.includeArtistCG = !searchConfig.includeArtistCG),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeArtistCG = true;
            }),
      ),
      (
        name: 'Cosplay',
        enabled: searchConfig.includeCosplay,
        toggle: () => setState(() => searchConfig.includeCosplay = !searchConfig.includeCosplay),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeCosplay = true;
            }),
      ),
      (
        name: 'Non-H',
        enabled: searchConfig.includeNonH,
        toggle: () => setState(() => searchConfig.includeNonH = !searchConfig.includeNonH),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeNonH = true;
            }),
      ),
      (
        name: 'Asian Porn',
        enabled: searchConfig.includeAsianPorn,
        toggle: () => setState(() => searchConfig.includeAsianPorn = !searchConfig.includeAsianPorn),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeAsianPorn = true;
            }),
      ),
      (
        name: 'Western',
        enabled: searchConfig.includeWestern,
        toggle: () => setState(() => searchConfig.includeWestern = !searchConfig.includeWestern),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeWestern = true;
            }),
      ),
      (
        name: 'Misc',
        enabled: searchConfig.includeMisc,
        toggle: () => setState(() => searchConfig.includeMisc = !searchConfig.includeMisc),
        solo: () => setState(() {
              searchConfig.disableAllCategories();
              searchConfig.includeMisc = true;
            }),
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < items.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 7),
            child: Row(
              children: [
                Expanded(
                  child: _buildCategoryPill(
                    label: items[i].name,
                    enabled: items[i].enabled,
                    color: UIConfig.galleryCategoryColor[items[i].name],
                    onTap: items[i].toggle,
                    onLongPress: items[i].solo,
                    onSecondaryTap: items[i].solo,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildCategoryPill(
                    label: items[i + 1].name,
                    enabled: items[i + 1].enabled,
                    color: UIConfig.galleryCategoryColor[items[i + 1].name],
                    onTap: items[i + 1].toggle,
                    onLongPress: items[i + 1].solo,
                    onSecondaryTap: items[i + 1].solo,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCategoryPill({
    required String label,
    required bool enabled,
    Color? color,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    VoidCallback? onSecondaryTap,
  }) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color baseColor = color ?? Theme.of(context).colorScheme.primary;
    final bool brightColor = baseColor.computeLuminance() > 0.62;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap?.call();
        },
        onLongPress: onLongPress,
        onSecondaryTap: onSecondaryTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? baseColor.withValues(alpha: isDark ? 0.86 : 0.94)
                : IOS27Palette.fill(context).withValues(alpha: isDark ? 0.65 : 0.72),
            borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
            border: Border.all(
              color: enabled
                  ? Colors.white.withValues(alpha: isDark ? 0.18 : 0.28)
                  : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05)),
              width: 0.5,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: enabled ? FontWeight.w600 : FontWeight.w500,
              letterSpacing: -0.15,
              color: enabled
                  ? (brightColor ? Colors.black87 : Colors.white)
                  : IOS27Palette.tertiaryLabel(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageSelector() {
    final List<IOS27PickerOption<String?>> options = [
      IOS27PickerOption<String?>(value: null, label: 'nope'.tr),
      ...LocaleConsts.language2Abbreviation.keys
          .where((language) => language != 'japanese')
          .map((language) => IOS27PickerOption<String?>(value: language, label: language.capitalizeFirst!)),
    ];

    return IOS27PickerTile<String?>(
      title: 'language'.tr,
      value: searchConfig.language,
      options: options,
      onChanged: (String? newValue) => setState(() => searchConfig.language = newValue),
    );
  }

  Widget _buildSearchExpungedGalleriesSwitch() {
    return IOS27SwitchTile(
      title: 'onlySearchExpungedGalleries'.tr,
      value: searchConfig.onlySearchExpungedGalleries,
      onChanged: (bool value) => setState(() => searchConfig.onlySearchExpungedGalleries = value),
    );
  }

  Widget _buildOnlySearchGalleriesWithTorrentsSwitch() {
    return IOS27SwitchTile(
      title: 'onlyShowGalleriesWithTorrents'.tr,
      value: searchConfig.onlyShowGalleriesWithTorrents,
      onChanged: (bool value) => setState(() => searchConfig.onlyShowGalleriesWithTorrents = value),
    );
  }

  Widget _buildPageRangeSelector() {
    final bool isDark = IOS27Palette.isDark(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'pagesBetween'.tr,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w400,
                      color: IOS27Palette.label(context),
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => toast('pageRangeSelectHint'.tr, isShort: false),
                    child: Icon(
                      CupertinoIcons.question_circle,
                      size: 16,
                      color: IOS27Palette.tertiaryLabel(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 54,
            height: 32,
            child: CupertinoTextField(
              controller: _pageAtLeastController,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'\d'))],
              textAlign: TextAlign.center,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              style: TextStyle(fontSize: 13.5, color: IOS27Palette.label(context)),
              decoration: BoxDecoration(
                color: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.85 : 0.72),
                borderRadius: BorderRadius.circular(10),
              ),
              onChanged: (value) => searchConfig.pageAtLeast = value.isEmpty ? null : int.parse(value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'to'.tr,
              style: TextStyle(fontSize: 13, color: IOS27Palette.secondaryLabel(context)),
            ),
          ),
          SizedBox(
            width: 54,
            height: 32,
            child: CupertinoTextField(
              controller: _pageAtMostController,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'\d'))],
              textAlign: TextAlign.center,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              style: TextStyle(fontSize: 13.5, color: IOS27Palette.label(context)),
              decoration: BoxDecoration(
                color: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.85 : 0.72),
                borderRadius: BorderRadius.circular(10),
              ),
              onChanged: (value) => searchConfig.pageAtMost = value.isEmpty ? null : int.parse(value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSelector() {
    return IOS27PickerTile<int>(
      title: 'minimumRating'.tr,
      value: searchConfig.minimumRating,
      options: const [
        IOS27PickerOption<int>(value: 1, label: '1 ★'),
        IOS27PickerOption<int>(value: 2, label: '2 ★'),
        IOS27PickerOption<int>(value: 3, label: '3 ★'),
        IOS27PickerOption<int>(value: 4, label: '4 ★'),
        IOS27PickerOption<int>(value: 5, label: '5 ★'),
      ],
      onChanged: (int newValue) => setState(() => searchConfig.minimumRating = newValue),
    );
  }

  Widget _buildDisableFilterForLanguageSwitch() {
    return IOS27SwitchTile(
      title: 'disableFilterForLanguage'.tr,
      value: searchConfig.disableFilterForLanguage,
      onChanged: (bool value) => setState(() => searchConfig.disableFilterForLanguage = value),
    );
  }

  Widget _buildDisableFilterForUploaderSwitch() {
    return IOS27SwitchTile(
      title: 'disableFilterForUploader'.tr,
      value: searchConfig.disableFilterForUploader,
      onChanged: (bool value) => setState(() => searchConfig.disableFilterForUploader = value),
    );
  }

  Widget _buildDisableFilterForTagsSwitch() {
    return IOS27SwitchTile(
      title: 'disableFilterForTags'.tr,
      value: searchConfig.disableFilterForTags,
      onChanged: (bool value) => setState(() => searchConfig.disableFilterForTags = value),
    );
  }

  void _resetAllConfig() {
    hideSuggestions();
    setState(() {
      searchConfig = SearchConfig(searchType: searchConfig.searchType);
      _keywordController.clear();
      _pageAtLeastController.clear();
      _pageAtMostController.clear();
      suggestions.clear();
      isDoubleBackspace = false;
    });
  }

  Future<void> _handleDeleteConfig() async {
    bool? result = await Get.dialog(EHDialog(title: '${'delete'.tr}?'));

    if (result == true) {
      quickSearchService.removeQuickSearch(quickSearchName!);
      backRoute();
    }
  }

  /// double backspace to delete last selected tag
  void _handleDeleteTag(KeyEvent event) {
    if (event is! KeyDownEvent) {
      return;
    }
    if (event.logicalKey != LogicalKeyboardKey.backspace) {
      return;
    }
    if (searchConfig.keyword?.isNotEmpty ?? false) {
      return;
    }
    if (searchConfig.tags?.isEmpty ?? true) {
      return;
    }
    if (!isDoubleBackspace) {
      isDoubleBackspace = true;
      return;
    }
    isDoubleBackspace = false;
    setState(() => searchConfig.tags!.removeLast());
  }

  /// search only if there's no timer active (300ms)
  Future<void> waitAndSearchTags(String keyword) async {
    if (keyword.isEmpty) {
      hideSuggestions();
      return;
    }

    /// only search after 300ms
    debouncing.debounce(() => searchTags(keyword));
  }

  Future<void> searchTags(String keyword) async {
    log.info('search for ${searchConfig.keyword}');

    /// chinese => database; other => EH api
    if (tagTranslationService.isReady) {
      suggestions = await tagTranslationService.searchTags(keyword, limit: 100);
    } else {
      try {
        String lastPart = keyword.split(' ').last;
        String effectivePart = lastPart;
        String? operator;
        if (lastPart.startsWith('-') || lastPart.startsWith('~')) {
          operator = lastPart[0];
          effectivePart = lastPart.substring(1);
        }

        if (effectivePart.isEmpty) {
          suggestions = [];
        } else {
          List<EHRawTag> tags = await ehRequest.requestTagSuggestion(effectivePart, EHSpiderParser.tagSuggestion2TagList);
          suggestions = tags
              .map((t) => (
                    searchText: keyword,
                    matchStart: keyword.length - lastPart.length,
                    matchEnd: keyword.length,
                    tagData: TagData(namespace: t.namespace, key: t.key),
                    operator: operator,
                    score: 0.0,
                    namespaceMatch: t.namespace.contains(effectivePart)
                        ? (start: t.namespace.indexOf(effectivePart), end: t.namespace.indexOf(effectivePart) + effectivePart.length)
                        : null,
                    translatedNamespaceMatch: null,
                    keyMatch:
                        t.key.contains(effectivePart) ? (start: t.key.indexOf(effectivePart), end: t.key.indexOf(effectivePart) + effectivePart.length) : null,
                    tagNameMatch: null,
                  ))
              .toList();
        }
      } on DioException catch (e) {
        log.error('Request tag suggestion failed', e);
        suggestions = [];
      }
    }

    if (!mounted) {
      return;
    }

    showSuggestions(keyword);
  }

  void showSuggestions(String keyword) {
    if (_isShowingSuggestions) {
      overlayEntry?.remove();
    }

    if (suggestions.isEmpty) {
      overlayEntry = null;
      _isShowingSuggestions = false;
      return;
    }

    overlayEntry = _buildSuggestions(keyword);
    Overlay.of(context).insert(overlayEntry!);

    _isShowingSuggestions = true;
  }

  void hideSuggestions() {
    overlayEntry?.remove();
    overlayEntry = null;
    _isShowingSuggestions = false;
  }

  void addSearchTag(TagData tag) {
    searchConfig.tags ??= [];
    if (searchConfig.tags!.singleWhereOrNull((t) => t.namespace == tag.namespace && t.key == tag.key) != null) {
      return;
    }

    setState(() {
      searchConfig.tags!.add(tag);
    });
  }

  void checkAndBack() {
    hideSuggestions();

    if (widget.type == EHSearchConfigDialogType.filter) {
      backRoute(result: {'searchConfig': searchConfig, 'quickSearchName': quickSearchName});
      return;
    }

    if (quickSearchName?.isEmpty ?? true) {
      toast('pleaseInputValidName'.tr);
      return;
    }

    backRoute(result: {'searchConfig': searchConfig, 'quickSearchName': quickSearchName});
  }
}

class SearchSuggestionList extends StatelessWidget {
  final String currentKeyword;
  final List<TagAutoCompletionMatch> suggestions;
  final ValueChanged<TagData> onTapSuggestion;
  final ScrollController scrollController;

  const SearchSuggestionList({
    Key? key,
    required this.currentKeyword,
    required this.suggestions,
    required this.onTapSuggestion,
    required this.scrollController,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return EHWheelSpeedController(
      controller: scrollController,
      child: ListView.separated(
        itemCount: suggestions.length,
        padding: const EdgeInsets.symmetric(vertical: 4),
        shrinkWrap: true,
        controller: scrollController,
        separatorBuilder: (_, __) => Divider(
          height: 0.5,
          thickness: 0.5,
          indent: 36,
          color: IOS27Palette.separator(context).withValues(alpha: isDark ? 0.50 : 0.30),
        ),
        itemBuilder: (_, index) {
          final TagAutoCompletionMatch item = suggestions[index];
          return FadeIn(
            duration: const Duration(milliseconds: 240),
            child: InkWell(
              onTap: () => onTapSuggestion(item.tagData),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.tag, size: 14, color: IOS27Palette.tertiaryLabel(context)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          highlightRawTag(
                            context,
                            item,
                            TextStyle(
                              fontSize: UIConfig.searchDialogSuggestionTitleTextSize,
                              color: IOS27Palette.label(context),
                            ),
                            TextStyle(
                              fontSize: UIConfig.searchDialogSuggestionTitleTextSize,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                            singleLine: true,
                          ),
                          if (item.tagData.tagName != null) ...[
                            const SizedBox(height: 2),
                            highlightTranslatedTag(
                              context,
                              item,
                              TextStyle(
                                fontSize: UIConfig.searchDialogSuggestionSubTitleTextSize,
                                color: IOS27Palette.secondaryLabel(context),
                              ),
                              TextStyle(
                                fontSize: UIConfig.searchDialogSuggestionSubTitleTextSize,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                              singleLine: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

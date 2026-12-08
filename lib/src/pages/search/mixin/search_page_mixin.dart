import 'package:animate_do/animate_do.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/pages/base/base_page.dart';
import 'package:jhentai/src/pages/details/details_page_logic.dart';
import 'package:jhentai/src/pages/gallery_image/gallery_image_page_logic.dart';
import 'package:jhentai/src/pages/search/mixin/search_page_logic_mixin.dart';
import 'package:jhentai/src/pages/search/mixin/search_page_state_mixin.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/utils/search_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../database/database.dart';
import '../../../model/gallery_tag.dart';
import '../../../model/search_history.dart';
import '../../../routes/routes.dart';
import '../../../service/search_history_service.dart';
import '../../../service/tag_translation_service.dart';
import '../../../utils/route_util.dart';
import '../../../widget/eh_search_config_dialog.dart';
import '../../../widget/eh_tag.dart';
import '../../../widget/eh_wheel_speed_controller.dart';

mixin SearchPageMixin<L extends SearchPageLogicMixin, S extends SearchPageStateMixin> on BasePage<L, S> {
  @override
  L get logic;

  @override
  S get state;

  List<Widget> buildActionButtons({VisualDensity? visualDensity, double? compactSize, double? spacing}) {
    final double buttonSize = compactSize ?? 34;
    final double iconSize = buttonSize * 0.48;

    final List<Widget> buttons = [
      Center(
        child: LiquidGlassIconButton(
          size: buttonSize,
          icon: Icon(CupertinoIcons.paperclip, size: iconSize),
          onPressed: logic.handleFileSearch,
        ),
      ),
      Center(
        child: LiquidGlassIconButton(
          size: buttonSize,
          icon: Icon(CupertinoIcons.paperplane, size: iconSize),
          onPressed: logic.handleTapJumpButton,
        ),
      ),
      Center(
        child: LiquidGlassIconButton(
          size: buttonSize,
          icon: Icon(
            state.bodyType == SearchPageBodyType.galleries ? CupertinoIcons.search : CupertinoIcons.photo_on_rectangle,
            size: iconSize,
          ),
          onPressed: logic.toggleBodyType,
        ),
      ),
      Center(
        child: LiquidGlassIconButton(
          size: buttonSize,
          icon: Icon(CupertinoIcons.slider_horizontal_3, size: iconSize),
          onPressed: () => logic.handleTapFilterButton(EHSearchConfigDialogType.filter),
        ),
      ),
      Center(
        child: LiquidGlassIconButton(
          size: buttonSize,
          icon: Icon(CupertinoIcons.ellipsis, size: iconSize),
          onPressed: () => toRoute(Routes.quickSearch),
        ),
      ),
    ];

    final double resolvedSpacing = spacing ?? 6;

    return [
      for (int i = 0; i < buttons.length; i++) ...[
        if (i > 0) SizedBox(width: resolvedSpacing),
        buttons[i],
      ],
    ];
  }

  Widget buildSearchField() {
    return GetBuilder<L>(
      global: false,
      init: logic,
      id: logic.searchFieldId,
      builder: (_) => Builder(
        builder: (context) {
          final bool isDark = IOS27Palette.isDark(context);
          final Color accent = Theme.of(context).colorScheme.primary;
          final double fieldHeight = styleSetting.isInDesktopLayout ? 36 : 38;

          return SizedBox(
            height: fieldHeight,
            child: FutureBuilder(
              future: state.searchConfigInitCompleter.future,
              builder: (_, __) {
                final String? activeTags = state.searchConfig.tags?.isEmpty ?? true
                    ? null
                    : state.searchConfig.computeTagKeywords(withTranslation: false, separator: ' / ');

                return Container(
                  height: fieldHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.11)
                        : const Color(0xFF767680).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Colors.black.withValues(alpha: 0.05),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            logic.handleClearAndRefresh();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                            child: Icon(
                              CupertinoIcons.search,
                              size: 16.5,
                              color: IOS27Palette.secondaryLabel(context),
                            ),
                          ),
                        ),
                      ),
                      if (activeTags != null && activeTags.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 136),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: isDark ? 0.24 : 0.14),
                              borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
                            ),
                            child: Text(
                              activeTags,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          focusNode: state.searchFieldFocusNode,
                          textInputAction: TextInputAction.search,
                          controller: TextEditingController.fromValue(
                            TextEditingValue(
                              text: state.searchConfig.keyword ?? '',

                              /// make cursor stay at last letter
                              selection: TextSelection.fromPosition(TextPosition(offset: state.searchConfig.keyword?.length ?? 0)),
                            ),
                          ),
                          style: TextStyle(
                            fontSize: 14.5,
                            color: IOS27Palette.label(context),
                            letterSpacing: -0.15,
                          ),
                          textAlignVertical: TextAlignVertical.center,
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            hintText: 'search'.tr,
                            hintStyle: TextStyle(
                              fontSize: 14.5,
                              color: IOS27Palette.tertiaryLabel(context),
                            ),
                            contentPadding: EdgeInsets.zero,
                          ),
                          onTap: () {
                            if (state.bodyType == SearchPageBodyType.galleries) {
                              state.hideSearchHistory = false;
                              logic.toggleBodyType();
                            }
                          },
                          onChanged: logic.onInputChanged,
                          onSubmitted: (_) => logic.handleClearAndRefresh(),
                        ),
                      ),
                      const SizedBox(width: 4),
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            logic.handleTapClearButton();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                            child: Icon(
                              CupertinoIcons.xmark_circle_fill,
                              size: 16.5,
                              color: IOS27Palette.tertiaryLabel(context),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget buildOpenGalleryArea() {
    if (state.inputGalleryUrl == null && state.inputGalleryImagePageUrl == null) {
      return const SizedBox();
    }

    return Builder(
      builder: (context) {
        final double topInset = MediaQuery.paddingOf(context).top;
        final Color accent = Theme.of(context).colorScheme.primary;

        return Padding(
          padding: EdgeInsets.only(top: topInset + 12),
          child: IOS27GroupedSection(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              IOS27NavigationTile(
                leading: IOS27IconBadge(
                  icon: CupertinoIcons.arrow_up_right_square_fill,
                  color: accent,
                  size: 30,
                ),
                title: 'openGallery'.tr,
                subtitle: state.inputGalleryUrl?.url ?? state.inputGalleryImagePageUrl!.url,
                onTap: () {
                  state.searchFieldFocusNode.unfocus();

                  if (state.inputGalleryUrl != null) {
                    toRoute(Routes.details, arguments: DetailsPageArgument(galleryUrl: state.inputGalleryUrl!));
                  } else if (state.inputGalleryImagePageUrl != null) {
                    toRoute(Routes.imagePage, arguments: GalleryImagePageArgument(galleryImagePageUrl: state.inputGalleryImagePageUrl!));
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget buildSuggestionAndHistoryBody(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    return EHWheelSpeedController(
      controller: state.scrollController,
      child: CustomScrollView(
        key: const PageStorageKey('suggestionBody'),
        controller: state.scrollController,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        scrollBehavior: UIConfig.scrollBehaviourWithScrollBarWithMouse,
        slivers: [
          if (topInset > 0) SliverToBoxAdapter(child: SizedBox(height: topInset)),
          if (searchHistoryService.histories.isNotEmpty) buildSearchHistory(),
          if (searchHistoryService.histories.isNotEmpty) buildButtons(context),
          buildSuggestions(context),
        ],
      ),
    );
  }

  Widget buildSearchHistory() {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      sliver: SliverToBoxAdapter(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: UIConfig.searchPageAnimationDuration),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: SizeTransition(sizeFactor: animation, child: child)),
          child: state.hideSearchHistory
              ? const SizedBox.shrink()
              : Builder(
                  builder: (context) {
                    final bool isDark = IOS27Palette.isDark(context);
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: IOS27Palette.cardSurface(context),
                        borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.04),
                          width: 0.5,
                        ),
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                      child: buildHistoryChips(),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget buildHistoryChips() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 7,
            children: searchHistoryService.histories.map(buildHistoryChip).toList(),
          ),
        ),
      ],
    );
  }

  Widget buildHistoryChip(SearchHistory history) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          if (state.inDeleteSearchHistoryMode) {
            logic.handleDeleteSearchHistory(history);
          } else {
            newSearch(keyword: '${history.rawKeyword} ');
          }
        },
        onLongPress: state.inDeleteSearchHistoryMode
            ? null
            : () {
                if (state.searchConfigInitCompleter.isCompleted) {
                  state.searchConfig.keyword = '${(state.searchConfig.keyword ?? '').trimLeft()} ${history.rawKeyword}';
                  logic.update([logic.searchFieldId]);
                }
              },
        child: EHTag(
          tag: GalleryTag(
            tagData: TagData(
              namespace: '',
              key: state.enableSearchHistoryTranslation ? history.translatedKeyword ?? history.rawKeyword : history.rawKeyword,
            ),
          ),
          inDeleteMode: state.inDeleteSearchHistoryMode,
        ),
      ),
    );
  }

  Widget buildButtons(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      sliver: SliverToBoxAdapter(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.searchPageAnimationDuration),
              child: state.hideSearchHistory || !tagTranslationService.isReady
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _buildHistoryActionPill(
                        context: context,
                        icon: CupertinoIcons.textformat,
                        color: state.enableSearchHistoryTranslation ? accent : IOS27Palette.secondaryLabel(context),
                        backgroundColor: state.enableSearchHistoryTranslation
                            ? accent.withValues(alpha: isDark ? 0.22 : 0.12)
                            : IOS27Palette.fill(context).withValues(alpha: 0.7),
                        onTap: logic.toggleEnableSearchHistoryTranslation,
                      ),
                    ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: UIConfig.searchPageAnimationDuration),
              child: _buildHistoryActionPill(
                key: ValueKey<String>('${state.hideSearchHistory}_${state.inDeleteSearchHistoryMode}'),
                context: context,
                icon: state.hideSearchHistory
                    ? CupertinoIcons.eye
                    : state.inDeleteSearchHistoryMode
                        ? CupertinoIcons.xmark
                        : CupertinoIcons.trash,
                color: state.hideSearchHistory || state.inDeleteSearchHistoryMode
                    ? IOS27Palette.label(context)
                    : IOS27Palette.appleRed(context),
                backgroundColor: !state.hideSearchHistory && !state.inDeleteSearchHistoryMode
                    ? IOS27Palette.appleRed(context).withValues(alpha: isDark ? 0.18 : 0.10)
                    : IOS27Palette.fill(context).withValues(alpha: 0.7),
                onTap: state.hideSearchHistory ? logic.toggleHideSearchHistory : logic.toggleDeleteSearchHistoryMode,
                onLongPress: state.hideSearchHistory ? null : logic.handleClearAllSearchHistories,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryActionPill({
    Key? key,
    required BuildContext context,
    required IconData icon,
    required Color color,
    required Color backgroundColor,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    return MouseRegion(
      key: key,
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        onLongPress: onLongPress,
        child: Container(
          width: 34,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  Widget buildSuggestions(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final int total = state.suggestions.length;

    return SliverPadding(
      padding: const EdgeInsets.only(top: 10, bottom: 400),
      sliver: SliverList.builder(
        itemCount: total,
        itemBuilder: (context, index) {
          final bool isFirst = index == 0;
          final bool isLast = index == total - 1;
          final BorderRadius radius = BorderRadius.vertical(
            top: isFirst ? const Radius.circular(IOS27Palette.cardRadius) : Radius.zero,
            bottom: isLast ? const Radius.circular(IOS27Palette.cardRadius) : Radius.zero,
          );
          final TagAutoCompletionMatch suggestion = state.suggestions[index];

          return FadeIn(
            duration: const Duration(milliseconds: 280),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: radius,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: IOS27Palette.cardSurface(context),
                    border: Border(
                      top: isFirst
                          ? BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.04),
                              width: 0.5,
                            )
                          : BorderSide.none,
                      bottom: isLast
                          ? BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.04),
                              width: 0.5,
                            )
                          : BorderSide.none,
                      left: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.04),
                        width: 0.5,
                      ),
                      right: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.04),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            if (state.searchConfigInitCompleter.isCompleted) {
                              state.searchConfig.keyword =
                                  (state.searchConfig.keyword?.substring(0, suggestion.matchStart) ?? '') +
                                  (suggestion.operator ?? '') +
                                  '${suggestion.tagData.namespace}:"${suggestion.tagData.key}\$" ';
                              state.searchFieldFocusNode.requestFocus();
                              logic.update([logic.searchFieldId]);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.search,
                                  size: 16,
                                  color: IOS27Palette.tertiaryLabel(context),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      highlightRawTag(
                                        context,
                                        suggestion,
                                        TextStyle(
                                          fontSize: UIConfig.searchPageSuggestionTitleTextSize,
                                          color: IOS27Palette.label(context),
                                        ),
                                        TextStyle(
                                          fontSize: UIConfig.searchPageSuggestionTitleTextSize,
                                          fontWeight: FontWeight.w600,
                                          color: accent,
                                        ),
                                      ),
                                      if (suggestion.tagData.tagName != null) ...[
                                        const SizedBox(height: 2),
                                        highlightTranslatedTag(
                                          context,
                                          suggestion,
                                          TextStyle(
                                            fontSize: UIConfig.searchPageSuggestionSubTitleTextSize,
                                            color: IOS27Palette.secondaryLabel(context),
                                          ),
                                          TextStyle(
                                            fontSize: UIConfig.searchPageSuggestionSubTitleTextSize,
                                            fontWeight: FontWeight.w600,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  CupertinoIcons.arrow_up_left,
                                  size: 14,
                                  color: IOS27Palette.tertiaryLabel(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!isLast)
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 42,
                          color: IOS27Palette.separator(context).withValues(alpha: isDark ? 0.50 : 0.32),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

RichText highlightRawTag(BuildContext context, TagAutoCompletionMatch match, TextStyle? style, TextStyle? highlightStyle, {bool singleLine = false}) {
  List<TextSpan> children = <TextSpan>[];

  if (match.namespaceMatch == null) {
    children.add(TextSpan(text: match.tagData.namespace, style: style));
  } else {
    children.addAll(
      [
        TextSpan(text: match.tagData.namespace.substring(0, match.namespaceMatch!.start), style: style),
        TextSpan(text: match.tagData.namespace.substring(match.namespaceMatch!.start, match.namespaceMatch!.end), style: highlightStyle),
        TextSpan(text: match.tagData.namespace.substring(match.namespaceMatch!.end), style: style),
      ],
    );
  }

  bool namespaceTotalMatch = match.namespaceMatch != null && match.namespaceMatch!.start == 0 && match.namespaceMatch!.end == match.tagData.namespace.length;
  children.add(TextSpan(text: ' : ', style: namespaceTotalMatch ? highlightStyle : style));

  if (match.keyMatch == null) {
    children.add(TextSpan(text: match.tagData.key, style: style));
  } else {
    children.addAll(
      [
        TextSpan(text: match.tagData.key.substring(0, match.keyMatch!.start), style: style),
        TextSpan(text: match.tagData.key.substring(match.keyMatch!.start, match.keyMatch!.end), style: highlightStyle),
        TextSpan(text: match.tagData.key.substring(match.keyMatch!.end), style: style),
      ],
    );
  }

  return RichText(
    text: TextSpan(children: children),
    maxLines: singleLine ? 1 : null,
    overflow: TextOverflow.ellipsis,
  );
}

RichText highlightTranslatedTag(BuildContext context, TagAutoCompletionMatch match, TextStyle? style, TextStyle? highlightStyle, {bool singleLine = false}) {
  List<TextSpan> children = <TextSpan>[];
  if (match.tagData.translatedNamespace == null || match.tagData.tagName == null) {
    return RichText(text: TextSpan(children: children));
  }

  if (match.translatedNamespaceMatch == null) {
    children.add(TextSpan(text: match.tagData.translatedNamespace, style: style));
  } else {
    children.addAll(
      [
        TextSpan(text: match.tagData.translatedNamespace!.substring(0, match.translatedNamespaceMatch!.start), style: style),
        TextSpan(
            text: match.tagData.translatedNamespace!.substring(match.translatedNamespaceMatch!.start, match.translatedNamespaceMatch!.end),
            style: highlightStyle),
        TextSpan(text: match.tagData.translatedNamespace!.substring(match.translatedNamespaceMatch!.end), style: style),
      ],
    );
  }

  bool translatedNamespaceTotalMatch = match.translatedNamespaceMatch != null &&
      match.translatedNamespaceMatch!.start == 0 &&
      match.translatedNamespaceMatch!.end == match.tagData.translatedNamespace!.length;
  children.add(TextSpan(text: ' : ', style: translatedNamespaceTotalMatch ? highlightStyle : style));

  if (match.tagNameMatch == null) {
    children.add(TextSpan(text: match.tagData.tagName!, style: style));
  } else {
    children.addAll(
      [
        TextSpan(text: match.tagData.tagName!.substring(0, match.tagNameMatch!.start), style: style),
        TextSpan(text: match.tagData.tagName!.substring(match.tagNameMatch!.start, match.tagNameMatch!.end), style: highlightStyle),
        TextSpan(text: match.tagData.tagName!.substring(match.tagNameMatch!.end), style: style),
      ],
    );
  }

  return RichText(
    text: TextSpan(children: children),
    maxLines: singleLine ? 1 : null,
    overflow: TextOverflow.ellipsis,
  );
}

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/extension/dio_exception_extension.dart';
import 'package:jhentai/src/model/gallery_note.dart';
import 'package:jhentai/src/setting/preference_setting.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';

import '../exception/eh_site_exception.dart';
import '../setting/favorite_setting.dart';
import '../service/log.dart';
import '../utils/route_util.dart';
import '../utils/snack_util.dart';

typedef GalleryNoteFetchFunction = Future<GalleryNote> Function();

class EHFavoriteDialog extends StatefulWidget {
  final int? selectedIndex;
  final bool needInitNote;
  final GalleryNoteFetchFunction? initNoteFuture;

  const EHFavoriteDialog({
    Key? key,
    this.selectedIndex,
    this.needInitNote = false,
    this.initNoteFuture,
  })  : assert(needInitNote == false || initNoteFuture != null),
        super(key: key);

  @override
  State<EHFavoriteDialog> createState() => _EHFavoriteDialogState();
}

class _EHFavoriteDialogState extends State<EHFavoriteDialog> {
  int? selectedIndex;

  final TextEditingController _controller = TextEditingController();

  bool remember = false;

  bool inNoteMode = false;

  LoadingState _loadingState = LoadingState.idle;

  @override
  void initState() {
    selectedIndex = widget.selectedIndex;
    if (widget.needInitNote) {
      _initFavoriteNote();
    } else {
      _loadingState = LoadingState.success;
    }

    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return SimpleDialog(
      backgroundColor: IOS27Palette.elevatedSurface(context),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
        side: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      title: Center(
        child: Text(
          'chooseFavorite'.tr,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: IOS27Palette.label(context),
          ),
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        LoadingStateIndicator(
          loadingState: _loadingState,
          useCupertinoIndicator: true,
          errorTapCallback: _initFavoriteNote,
          successWidgetBuilder: () => Obx(
            () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: IOS27Palette.cardSurface(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                      width: 0.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int index = 0; index < favoriteSetting.favoriteTagNames.length; index++) ...[
                        if (index > 0)
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 36,
                            color: IOS27Palette.separator(context).withValues(alpha: isDark ? 0.55 : 0.35),
                          ),
                        Material(
                          color: selectedIndex == index ? accent.withValues(alpha: isDark ? 0.20 : 0.10) : Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              backRoute(
                                result: (
                                  isDelete: index == selectedIndex,
                                  favIndex: index,
                                  note: _controller.text,
                                  remember: remember,
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: UIConfig.favoriteTagColor[index],
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      favoriteSetting.favoriteTagNames[index],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: selectedIndex == index ? FontWeight.w600 : FontWeight.w400,
                                        color: selectedIndex == index ? accent : IOS27Palette.label(context),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    favoriteSetting.favoriteCounts[index].toString(),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: IOS27Palette.secondaryLabel(context),
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  if (selectedIndex == index) ...[
                                    const SizedBox(width: 6),
                                    Icon(CupertinoIcons.checkmark, size: 15, color: accent),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      if (preferenceSetting.enableDefaultFavorite.isTrue) ...[
                        Expanded(
                          child: Text(
                            'asYourDefault'.tr,
                            style: TextStyle(fontSize: 13.5, color: IOS27Palette.secondaryLabel(context)),
                          ),
                        ),
                        Transform.scale(
                          scale: 0.82,
                          child: CupertinoSwitch(
                            value: remember,
                            activeTrackColor: IOS27Palette.appleGreen(context),
                            onChanged: (value) {
                              HapticFeedback.selectionClick();
                              setState(() => remember = value);
                            },
                          ),
                        ),
                      ] else
                        const Spacer(),
                      const SizedBox(width: 4),
                      Material(
                        color: inNoteMode ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : IOS27Palette.fill(context).withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              inNoteMode = !inNoteMode;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Icon(
                              CupertinoIcons.pencil,
                              size: 18,
                              color: inNoteMode ? accent : IOS27Palette.secondaryLabel(context),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (inNoteMode)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 180),
                            child: TextField(
                              controller: _controller,
                              inputFormatters: [LengthLimitingTextInputFormatter(200)],
                              style: TextStyle(fontSize: 13, color: IOS27Palette.label(context)),
                              minLines: 1,
                              maxLines: 4,
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: IOS27Palette.fill(context).withValues(alpha: 0.65),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            minimumSize: const Size(0, 36),
                          ),
                          child: Text('OK'.tr, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                          onPressed: () {
                            if (selectedIndex == null) {
                              toast('addNoteHint'.tr);
                              return;
                            }

                            backRoute(
                              result: (
                                isDelete: false,
                                favIndex: selectedIndex,
                                note: _controller.text,
                                remember: remember,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _initFavoriteNote() async {
    assert(widget.initNoteFuture != null);

    if (_loadingState == LoadingState.loading) {
      return;
    }
    setState(() => _loadingState = LoadingState.loading);

    log.info('Get gallery favorite info');
    GalleryNote note;
    try {
      note = await widget.initNoteFuture!();
      _controller.text = note.note;
      setState(() {
        if (_controller.text.isNotEmpty) {
          inNoteMode = true;
        }
        _loadingState = LoadingState.success;
      });
    } on DioException catch (e) {
      log.error('getGalleryFavoriteInfoFailed'.tr, e.errorMsg);
      snack('getGalleryFavoriteInfoFailed'.tr, e.errorMsg ?? '', isShort: true);
      setState(() => _loadingState = LoadingState.error);
      return;
    } on EHSiteException catch (e) {
      log.error('getGalleryFavoriteInfoFailed'.tr, e.message);
      snack('getGalleryFavoriteInfoFailed'.tr, e.message, isShort: true);
      setState(() => _loadingState = LoadingState.error);
      return;
    } catch (e, s) {
      log.error('getGalleryFavoriteInfoFailed'.tr, e, s);
      snack('getGalleryFavoriteInfoFailed'.tr, e.toString(), isShort: true);
      setState(() => _loadingState = LoadingState.error);
      return;
    }
  }
}

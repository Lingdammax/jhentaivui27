import 'package:clipboard/clipboard.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/extension/string_extension.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/model/gallery_detail.dart';
import 'package:jhentai/src/setting/preference_setting.dart';
import 'package:jhentai/src/utils/date_util.dart';
import 'package:jhentai/src/utils/string_uril.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';

import '../utils/toast_util.dart';

class EHGalleryDetailDialog extends StatelessWidget {
  final GalleryDetail galleryDetail;

  const EHGalleryDetailDialog({Key? key, required this.galleryDetail}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final List<({String name, String? value})> items = [
      (name: 'gid'.tr, value: galleryDetail.galleryUrl.gid.toString()),
      (name: 'token'.tr, value: galleryDetail.galleryUrl.token),
      (name: 'galleryUrl'.tr, value: galleryDetail.galleryUrl.url),
      (name: 'title'.tr, value: galleryDetail.rawTitle),
      (name: 'japaneseTitle'.tr, value: galleryDetail.japaneseTitle),
      (name: 'category'.tr, value: galleryDetail.category),
      (name: 'uploader'.tr, value: galleryDetail.uploader),
      (
        name: 'publishTime'.tr,
        value: preferenceSetting.showUtcTime.isTrue ? galleryDetail.publishTime : DateUtil.transformUtc2LocalTimeString(galleryDetail.publishTime),
      ),
      (name: 'language'.tr, value: galleryDetail.language),
      (name: 'pageCount'.tr, value: galleryDetail.pageCount.toString()),
      (name: 'favoriteCount'.tr, value: galleryDetail.favoriteCount.toString()),
      (name: 'ratingCount'.tr, value: galleryDetail.ratingCount.toString()),
      (name: 'rating'.tr, value: galleryDetail.realRating.toString()),
    ];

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
      contentPadding: const EdgeInsets.all(14),
      children: [
        Container(
          decoration: BoxDecoration(
            color: IOS27Palette.cardSurface(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
              width: 0.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 0.5,
                    thickness: 0.5,
                    indent: 14,
                    color: IOS27Palette.separator(context).withValues(alpha: isDark ? 0.55 : 0.35),
                  ),
                _Item(name: items[i].name, value: items[i].value),
              ],
            ],
          ),
        ),
      ],
    ).enableMouseDrag(withScrollBar: false);
  }
}

class _Item extends StatelessWidget {
  final String name;
  final String? value;

  const _Item({Key? key, required this.name, this.value}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (!isEmptyOrNull(value)) {
            HapticFeedback.selectionClick();
            FlutterClipboard.copy(value!).then((value) => toast('hasCopiedToClipboard'.tr));
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: IOS27Palette.secondaryLabel(context),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: UIConfig.galleryDetailDialogItemValueMaxWidth),
                        child: Text(
                          value?.breakWord ?? '',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: IOS27Palette.label(context),
                          ),
                        ),
                      ),
                    ),
                    if (!isEmptyOrNull(value)) ...[
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          CupertinoIcons.doc_on_clipboard,
                          size: 13,
                          color: IOS27Palette.tertiaryLabel(context),
                        ),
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
  }
}

import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get_utils/src/extensions/internacionalization.dart';
import 'package:get/get_utils/src/extensions/widget_extensions.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';

import '../utils/route_util.dart';

class EHRatingDialog extends StatefulWidget {
  final double rating;
  final bool hasRated;

  const EHRatingDialog({Key? key, required this.rating, required this.hasRated}) : super(key: key);

  @override
  _EHRatingDialogState createState() => _EHRatingDialogState();
}

class _EHRatingDialogState extends State<EHRatingDialog> {
  late double rating = widget.rating;
  late bool hasRated = widget.hasRated;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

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
      contentPadding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      children: [
        Center(
          child: Text(
            rating.toString(),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: IOS27Palette.label(context),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        _buildRatingBar().marginOnly(top: 14),
        _buildSubmitButton().marginOnly(top: 18),
      ],
    );
  }

  Widget _buildRatingBar() {
    return Center(
      child: RatingBar.builder(
        unratedColor: UIConfig.galleryRatingStarUnRatedColor(context),
        minRating: 0.5,
        initialRating: max(rating, 0.5),
        itemCount: 5,
        allowHalfRating: true,
        itemSize: UIConfig.ratingDialogStarSize,
        itemPadding: const EdgeInsets.symmetric(horizontal: 3),
        updateOnDrag: true,
        itemBuilder: (context, index) => Icon(
          CupertinoIcons.star_fill,
          color: hasRated ? UIConfig.galleryRatingStarRatedColor(context) : UIConfig.galleryRatingStarColor,
        ),
        onRatingUpdate: (rating) => setState(() => this.rating = rating),
      ),
    );
  }

  Widget _buildSubmitButton() {
    final Color accent = Theme.of(context).colorScheme.primary;
    return Center(
      child: SizedBox(
        height: 44,
        width: max(UIConfig.ratingDialogButtonBoxWidth, 160),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            backRoute(result: rating);
          },
          child: Text('submit'.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

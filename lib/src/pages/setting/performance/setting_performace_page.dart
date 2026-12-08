import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../config/ui_config.dart';
import '../../../setting/performance_setting.dart';
import '../../../utils/text_input_formatter.dart';
import '../../../utils/toast_util.dart';

class SettingPerformancePage extends StatelessWidget {
  SettingPerformancePage({super.key});

  final TextEditingController maxGalleryNum4AnimationController =
      TextEditingController(text: performanceSetting.maxGalleryNum4Animation.value.toString());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('performanceSetting'.tr)),
      body: Builder(
        builder: (context) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
              children: [
                IOS27GroupedSection(
                  children: [
                    _buildMaxGalleryNum4Animation(context),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMaxGalleryNum4Animation(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'maxGalleryNum4Animation'.tr,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w400,
                    color: IOS27Palette.label(context),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'maxGalleryNum4AnimationHint'.tr,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    color: IOS27Palette.secondaryLabel(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 68,
            height: 34,
            child: TextField(
              controller: maxGalleryNum4AnimationController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: IOS27Palette.label(context)),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                IntRangeTextInputFormatter(minValue: 0),
              ],
              onSubmitted: (_) => _saveMaxGalleryNum4Animation(),
            ),
          ),
          const SizedBox(width: 4),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            minimumSize: const Size(30, 30),
            onPressed: _saveMaxGalleryNum4Animation,
            child: Icon(
              CupertinoIcons.checkmark_circle_fill,
              size: 22,
              color: UIConfig.resumePauseButtonColor(context),
            ),
          ),
        ],
      ),
    );
  }

  void _saveMaxGalleryNum4Animation() {
    int? value = int.tryParse(maxGalleryNum4AnimationController.value.text);
    if (value == null) {
      return;
    }
    HapticFeedback.selectionClick();
    performanceSetting.setMaxGalleryNum4Animation(value);
    toast('saveSuccess'.tr);
  }
}

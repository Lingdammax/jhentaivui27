import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/setting/mouse_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../utils/text_input_formatter.dart';
import '../../../utils/toast_util.dart';

class SettingMouseWheelPage extends StatelessWidget {
  const SettingMouseWheelPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('mouseWheelSetting'.tr)),
      body: Builder(
        builder: (context) => Obx(() {
          final TextEditingController wheelScrollSpeedController =
              TextEditingController(text: mouseSetting.wheelScrollSpeed.value.toString());

          void saveScrollSpeed() {
            double? value = double.tryParse(wheelScrollSpeedController.value.text);
            if (value == null) {
              return;
            }
            HapticFeedback.selectionClick();
            mouseSetting.saveWheelScrollSpeed(value);
            toast('saveSuccess'.tr);
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                children: [
                  IOS27GroupedSection(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'wheelScrollSpeed'.tr,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w400,
                                  color: IOS27Palette.label(context),
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 72,
                              height: 34,
                              child: TextField(
                                controller: wheelScrollSpeedController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 14, color: IOS27Palette.label(context)),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(RegExp(r'\d|\.')),
                                  DoubleRangeTextInputFormatter(minValue: 0),
                                ],
                                onSubmitted: (_) => saveScrollSpeed(),
                              ),
                            ),
                            const SizedBox(width: 4),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              minimumSize: const Size(30, 30),
                              onPressed: saveScrollSpeed,
                              child: Icon(
                                CupertinoIcons.checkmark_circle_fill,
                                size: 22,
                                color: UIConfig.resumePauseButtonColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

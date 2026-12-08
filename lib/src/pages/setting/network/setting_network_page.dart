import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/setting/network_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../routes/routes.dart';
import '../../../utils/route_util.dart';
import '../../../utils/text_input_formatter.dart';
import '../../../utils/toast_util.dart';

class SettingNetworkPage extends StatelessWidget {
  const SettingNetworkPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('networkSetting'.tr)),
      body: Builder(
        builder: (context) => Obx(
          () => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 10,
                  bottom: MediaQuery.paddingOf(context).bottom + 48,
                ),
                children: [
                  // Group 1: Connection & Proxy
                  IOS27GroupedSection(
                    children: [
                      _buildEnableDomainFronting(),
                      _buildProxyAddress(),
                    ],
                  ),

                  // Group 2: Cache
                  IOS27GroupedSection(
                    children: [
                      _buildPageCacheMaxAge(),
                      _buildCacheImageExpireDuration(),
                    ],
                  ),

                  // Group 3: Timeouts
                  IOS27GroupedSection(
                    children: [
                      _buildTimeoutTile(
                        context: context,
                        title: 'connectTimeout'.tr,
                        value: networkSetting.connectTimeout,
                        onSave: networkSetting.saveConnectTimeout,
                      ),
                      _buildTimeoutTile(
                        context: context,
                        title: 'receiveTimeout'.tr,
                        value: networkSetting.receiveTimeout,
                        onSave: networkSetting.saveReceiveTimeout,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEnableDomainFronting() {
    return IOS27SwitchTile(
      title: 'enableDomainFronting'.tr,
      subtitle: 'bypassSNIBlocking'.tr,
      value: networkSetting.enableDomainFronting.value,
      onChanged: networkSetting.saveEnableDomainFronting,
    );
  }

  Widget _buildProxyAddress() {
    return IOS27NavigationTile(
      title: 'proxyAddress'.tr,
      onTap: () => toRoute(Routes.proxy),
    );
  }

  Widget _buildPageCacheMaxAge() {
    return IOS27PickerTile<Duration>(
      title: 'pageCacheMaxAge'.tr,
      subtitle: 'pageCacheMaxAgeHint'.tr,
      value: networkSetting.pageCacheMaxAge.value,
      onChanged: networkSetting.savePageCacheMaxAge,
      options: [
        IOS27PickerOption(value: const Duration(minutes: 1), label: '1m'.tr),
        IOS27PickerOption(value: const Duration(minutes: 10), label: '10m'.tr),
        IOS27PickerOption(value: const Duration(hours: 1), label: '1h'.tr),
        IOS27PickerOption(value: const Duration(days: 1), label: '1d'.tr),
        IOS27PickerOption(value: const Duration(days: 3), label: '3d'.tr),
      ],
    );
  }

  Widget _buildCacheImageExpireDuration() {
    return IOS27PickerTile<Duration>(
      title: 'cacheImageExpireDuration'.tr,
      subtitle: 'cacheImageExpireDurationHint'.tr,
      value: networkSetting.cacheImageExpireDuration.value,
      onChanged: networkSetting.saveCacheImageExpireDuration,
      options: [
        IOS27PickerOption(value: const Duration(days: 1), label: '1d'.tr),
        IOS27PickerOption(value: const Duration(days: 2), label: '2d'.tr),
        IOS27PickerOption(value: const Duration(days: 3), label: '3d'.tr),
        IOS27PickerOption(value: const Duration(days: 5), label: '5d'.tr),
        IOS27PickerOption(value: const Duration(days: 7), label: '7d'.tr),
        IOS27PickerOption(value: const Duration(days: 14), label: '14d'.tr),
        IOS27PickerOption(value: const Duration(days: 30), label: '30d'.tr),
      ],
    );
  }

  Widget _buildTimeoutTile({
    required BuildContext context,
    required String title,
    required RxInt value,
    required Future<void> Function(int) onSave,
  }) {
    return Obx(
      () => IOS27NavigationTile(
        title: title,
        trailingText: '${value.value} ms',
        onTap: () async {
          int? result = await showDialog<int>(
            context: context,
            builder: (context) => _TimeoutSettingDialog(title: title, initialValue: value.value),
          );
          if (result != null) {
            await onSave(result);
            toast('saveSuccess'.tr);
          }
        },
      ),
    );
  }
}

class _TimeoutSettingDialog extends StatefulWidget {
  final String title;
  final int initialValue;

  const _TimeoutSettingDialog({Key? key, required this.title, required this.initialValue}) : super(key: key);

  @override
  State<_TimeoutSettingDialog> createState() => _TimeoutSettingDialogState();
}

class _TimeoutSettingDialogState extends State<_TimeoutSettingDialog> {
  static const int min = 0;
  static const int max = 60000;
  static const int step = 500;

  late int value;
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    value = widget.initialValue.clamp(min, max);
    controller = TextEditingController(text: value.toString());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return AlertDialog(
      backgroundColor: IOS27Palette.elevatedSurface(context),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
        side: BorderSide(
          color: IOS27Palette.separator(context).withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
      title: Text(
        widget.title,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: IOS27Palette.label(context),
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: IOS27Palette.label(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'ms',
                  style: TextStyle(
                    fontSize: 14,
                    color: IOS27Palette.secondaryLabel(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: CupertinoSlider(
                value: value.toDouble(),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: (max - min) ~/ step,
                activeColor: accent,
                onChanged: (double v) => _setValue(v.round()),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: IOS27Palette.label(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                IntRangeTextInputFormatter(minValue: min, maxValue: max),
              ],
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: IOS27Palette.fill(context).withValues(alpha: 0.7),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                suffixText: 'ms',
                suffixStyle: TextStyle(fontSize: 13.5, color: IOS27Palette.secondaryLabel(context)),
                errorText: _hasError() ? 'invalid'.tr : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accent, width: 1.2),
                ),
              ),
              onSubmitted: (String text) => _confirm(),
              onChanged: (String text) {
                int? parsed = _parse();
                if (parsed != null) {
                  setState(() => value = parsed);
                } else {
                  setState(() {});
                }
              },
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: const Size(44, 36),
          onPressed: backRoute,
          child: Text(
            'cancel'.tr,
            style: TextStyle(fontSize: 15, color: IOS27Palette.secondaryLabel(context)),
          ),
        ),
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: const Size(44, 36),
          onPressed: _confirm,
          child: Text(
            'OK'.tr,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: accent),
          ),
        ),
      ],
    );
  }

  int? _parse() {
    int? parsed = int.tryParse(controller.text);
    if (parsed == null || parsed < min || parsed > max) {
      return null;
    }
    return parsed;
  }

  bool _hasError() => controller.text.isNotEmpty && _parse() == null;

  void _setValue(int newValue) {
    setState(() {
      value = newValue;
      controller.text = newValue.toString();
    });
  }

  void _confirm() {
    int? parsed = _parse();
    if (parsed == null) {
      return;
    }
    backRoute(result: parsed);
  }
}

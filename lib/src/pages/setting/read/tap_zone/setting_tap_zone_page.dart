import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/model/tap_zone_config.dart';
import 'package:jhentai/src/setting/read_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/tap_zone_guide_overlay.dart';

class SettingTapZonePage extends StatefulWidget {
  const SettingTapZonePage({super.key});

  @override
  State<SettingTapZonePage> createState() => _SettingTapZonePageState();
}

class _SettingTapZonePageState extends State<SettingTapZonePage> {
  late TapZoneConfig _config;

  @override
  void initState() {
    super.initState();
    _config = readSetting.tapZoneConfig;
  }

  void _update(TapZoneConfig config) {
    setState(() => _config = config);
    readSetting.saveTapZoneConfig(config);
  }

  void _setCellAction(int index) async {
    final TapZoneAction currentAction = _config.actions[index];
    TapZoneAction? action = await Get.dialog<TapZoneAction>(
      Builder(
        builder: (dialogContext) {
          final bool isDark = IOS27Palette.isDark(dialogContext);
          final Color accent = Theme.of(dialogContext).colorScheme.primary;
          return Dialog(
            backgroundColor: IOS27Palette.elevatedSurface(dialogContext),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
              side: BorderSide(
                color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06),
                width: 0.5,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'tapZoneAction'.tr,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          color: IOS27Palette.label(dialogContext),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Divider(
                      height: 0.5,
                      thickness: 0.5,
                      color: IOS27Palette.separator(dialogContext).withValues(alpha: 0.35),
                    ),
                    for (int i = 0; i < TapZoneAction.pickerOrder.length; i++) ...[
                      Builder(
                        builder: (_) {
                          final TapZoneAction option = TapZoneAction.pickerOrder[i];
                          final bool selected = currentAction == option;
                          return MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Get.back(result: option);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: TapZoneGuideOverlay.actionColor(option),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        option.i18nKey.tr,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                          color: IOS27Palette.label(dialogContext),
                                        ),
                                      ),
                                    ),
                                    if (selected) Icon(CupertinoIcons.checkmark, size: 17, color: accent),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (i < TapZoneAction.pickerOrder.length - 1)
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 44,
                          color: IOS27Palette.separator(dialogContext).withValues(alpha: 0.3),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (action == null || action == _config.actions[index]) {
      return;
    }
    List<TapZoneAction> actions = List.of(_config.actions);
    actions[index] = action;
    _update(_config.copyWith(actions: actions));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('tapZoneStyle'.tr)),
      body: Builder(
        builder: (context) => SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                children: [
                  IOS27GroupedSection(
                    header: 'tapZonePreset'.tr,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: _buildPresetSelector(context),
                      ),
                    ],
                  ),
                  IOS27GroupedSection(
                    header: 'tapZonePreview'.tr,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                        child: _buildPreview(context),
                      ),
                    ],
                  ),
                  IOS27GroupedSection(
                    header: 'tapZoneRatio'.tr,
                    children: [
                      _buildSlider(
                        context,
                        title: 'tapZoneLeftColumnRatio'.tr,
                        subtitle: '${'tapZoneRightColumnRatio'.tr}: ${_config.rightColumnWidthRatio}%',
                        value: _config.leftColumnWidthRatio,
                        max: 98,
                        onChanged: (v) => _update(
                          _config.copyWith(leftColumnWidthRatio: v, middleColumnWidthRatio: _config.middleColumnWidthRatio.clamp(1, 99 - v)),
                        ),
                      ),
                      _buildSlider(
                        context,
                        title: 'tapZoneMiddleColumnRatio'.tr,
                        subtitle: '${'tapZoneRightColumnRatio'.tr}: ${_config.rightColumnWidthRatio}%',
                        value: _config.middleColumnWidthRatio,
                        max: 99 - _config.leftColumnWidthRatio,
                        onChanged: (v) => _update(_config.copyWith(middleColumnWidthRatio: v)),
                      ),
                      _buildSlider(
                        context,
                        title: 'tapZoneTopRowRatio'.tr,
                        subtitle: '${'tapZoneBottomRowRatio'.tr}: ${_config.bottomRowHeightRatio}%',
                        value: _config.topRowHeightRatio,
                        max: 98,
                        onChanged: (v) => _update(
                          _config.copyWith(topRowHeightRatio: v, middleRowHeightRatio: _config.middleRowHeightRatio.clamp(1, 99 - v)),
                        ),
                      ),
                      _buildSlider(
                        context,
                        title: 'tapZoneMiddleRowRatio'.tr,
                        subtitle: '${'tapZoneBottomRowRatio'.tr}: ${_config.bottomRowHeightRatio}%',
                        value: _config.middleRowHeightRatio,
                        max: 99 - _config.topRowHeightRatio,
                        onChanged: (v) => _update(_config.copyWith(middleRowHeightRatio: v)),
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

  Widget _buildPresetSelector(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildPresetCard(context, preset: TapZoneConfig.classic(), label: 'tapZonePresetClassic'.tr),
        const SizedBox(width: 20),
        _buildPresetCard(context, preset: TapZoneConfig.vertical(), label: 'tapZonePresetVertical'.tr),
      ],
    );
  }

  Widget _buildPresetCard(BuildContext context, {required TapZoneConfig preset, required String label}) {
    final bool selected = _config == preset;
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          _update(preset);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: isDark ? 0.20 : 0.10) : IOS27Palette.fill(context).withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : IOS27Palette.separator(context).withValues(alpha: 0.4),
              width: selected ? 1.5 : 0.75,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMiniGrid(context, preset),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(CupertinoIcons.checkmark_circle_fill, size: 16, color: accent),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? accent : IOS27Palette.label(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniGrid(BuildContext context, TapZoneConfig config) {
    return Container(
      width: 56,
      height: 84,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: IOS27Palette.cardSurface(context),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: IOS27Palette.separator(context).withValues(alpha: 0.45), width: 0.75),
      ),
      child: Column(
        children: [
          for (int row = 0; row < 3; row++)
            Expanded(
              flex: [config.topRowHeightRatio, config.middleRowHeightRatio, config.bottomRowHeightRatio][row],
              child: Row(
                children: [
                  for (int col = 0; col < 3; col++)
                    Expanded(
                      flex: [config.leftColumnWidthRatio, config.middleColumnWidthRatio, config.rightColumnWidthRatio][col],
                      child: Container(
                        margin: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          color: TapZoneGuideOverlay.actionColor(config.actions[row * 3 + col]).withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    return Center(
      child: Container(
        width: 244,
        height: 364,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: IOS27Palette.fill(context).withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: IOS27Palette.separator(context).withValues(alpha: 0.45), width: 0.75),
        ),
        child: Column(
          children: [
            for (int row = 0; row < 3; row++)
              Expanded(
                flex: [_config.topRowHeightRatio, _config.middleRowHeightRatio, _config.bottomRowHeightRatio][row],
                child: Row(
                  children: [
                    for (int col = 0; col < 3; col++)
                      Expanded(
                        flex: [_config.leftColumnWidthRatio, _config.middleColumnWidthRatio, _config.rightColumnWidthRatio][col],
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _setCellAction(row * 3 + col);
                            },
                            child: Container(
                              margin: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                color: TapZoneGuideOverlay.actionColor(_config.actions[row * 3 + col]).withValues(alpha: isDark ? 0.34 : 0.24),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: TapZoneGuideOverlay.actionColor(_config.actions[row * 3 + col]).withValues(alpha: 0.5),
                                  width: 0.75,
                                ),
                              ),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.all(3),
                              child: Text(
                                _config.actions[row * 3 + col].i18nKey.tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: IOS27Palette.label(context),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlider(
    BuildContext context, {
    required String title,
    required String subtitle,
    required int value,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final bool canSlide = max > 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15.5,
                        color: IOS27Palette.label(context),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: IOS27Palette.secondaryLabel(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                constraints: const BoxConstraints(minWidth: 46),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
                decoration: BoxDecoration(
                  color: IOS27Palette.fill(context).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$value%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: IOS27Palette.label(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: CupertinoSlider(
              value: canSlide ? value.toDouble().clamp(1.0, max.toDouble()) : 1.0,
              min: canSlide ? 1.0 : 0.0,
              max: canSlide ? max.toDouble() : 1.0,
              divisions: canSlide ? max - 1 : null,
              activeColor: accent,
              onChanged: canSlide ? (v) => onChanged(v.round()) : null,
            ),
          ),
        ],
      ),
    );
  }
}

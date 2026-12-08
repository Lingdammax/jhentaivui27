import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';

import 'eh_group_name_selector.dart';

class EHDownloadDialog extends StatefulWidget {
  final String title;
  final String? currentGroup;
  final List<String> candidates;
  final bool showDownloadOriginalImageCheckBox;
  final bool downloadOriginalImage;
  final List<String> preferredGroups;

  const EHDownloadDialog({
    Key? key,
    required this.title,
    this.currentGroup,
    required this.candidates,
    this.showDownloadOriginalImageCheckBox = false,
    this.downloadOriginalImage = false,
    this.preferredGroups = const [],
  }) : super(key: key);

  @override
  State<EHDownloadDialog> createState() => _EHDownloadDialogState();
}

class _EHDownloadDialogState extends State<EHDownloadDialog> {
  late String group;
  late List<String> candidates;
  late bool downloadOriginalImage;

  @override
  void initState() {
    super.initState();

    group = widget.currentGroup ?? widget.candidates.firstOrNull ?? 'default'.tr;
    final validGroups = widget.candidates.toSet();
    candidates = <String>{...widget.preferredGroups.where(validGroups.contains), group, ...widget.candidates}.toList();
    downloadOriginalImage = widget.downloadOriginalImage;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    return AlertDialog(
      backgroundColor: IOS27Palette.elevatedSurface(context),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IOS27Palette.dialogRadius),
        side: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      title: Text(
        widget.title,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: IOS27Palette.label(context),
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      content: _buildBody(),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: IOS27Palette.secondaryLabel(context),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: backRoute,
          child: Text('cancel'.tr, style: const TextStyle(fontWeight: FontWeight.w500)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            if (group.isEmpty) {
              toast('invalid'.tr);
              backRoute();
              return;
            }
            backRoute(
              result: (group: group, downloadOriginalImage: downloadOriginalImage),
            );
          },
          child: Text('OK'.tr, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _buildBody() {
    return SizedBox(
      width: UIConfig.downloadDialogWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EHGroupNameSelector(
            currentGroup: widget.currentGroup ?? 'default'.tr,
            candidates: candidates,
            listener: (g) => group = g,
          ),
          if (widget.showDownloadOriginalImageCheckBox) _buildDownloadOriginalImageCheckBox().marginOnly(top: 14),
        ],
      ),
    );
  }

  Widget _buildDownloadOriginalImageCheckBox() {
    final bool isDark = IOS27Palette.isDark(context);
    return Container(
      width: UIConfig.downloadDialogWidth,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
          Expanded(
            child: Text(
              'downloadOriginalImage'.tr,
              style: TextStyle(
                fontSize: 13.5,
                color: IOS27Palette.label(context),
              ),
            ),
          ),
          Transform.scale(
            scale: 0.84,
            child: CupertinoSwitch(
              value: downloadOriginalImage,
              activeTrackColor: IOS27Palette.appleGreen(context),
              onChanged: (bool value) {
                HapticFeedback.selectionClick();
                setState(() => downloadOriginalImage = value);
              },
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:io';

import 'package:clipboard/clipboard.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/utils/screen_size_util.dart';
import 'package:jhentai/src/utils/string_uril.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:path/path.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../utils/toast_util.dart';

class LogPage extends StatefulWidget {
  const LogPage({Key? key}) : super(key: key);

  @override
  _LogPageState createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  late final File log;
  late final String logText;

  @override
  void initState() {
    super.initState();

    log = Get.arguments;
    logText = log.readAsStringSync();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text(basename(log.path)),
        actions: [
          if (!GetPlatform.isDesktop)
            LiquidGlassIconButton(
              size: 36,
              icon: const Icon(CupertinoIcons.share, size: 18),
              onPressed: _shareLog,
            ),
          LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.doc_on_doc, size: 17),
            onPressed: _copyLog,
          ),
        ],
      ),
      body: Builder(
        builder: (context) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 12,
            16,
            MediaQuery.paddingOf(context).bottom + 32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: IOS27Palette.cardSurface(context),
                  borderRadius: BorderRadius.circular(IOS27Palette.cardRadius),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.045),
                    width: 0.5,
                  ),
                ),
                child: SelectableText(
                  logText,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: IOS27Palette.label(context),
                    fontFamily: Platform.isAndroid ? 'monospace' : 'PingFang HK',
                    fontFamilyFallback: const ['Menlo', 'Consolas', 'monospace'],
                  ),
                ),
              ),
            ),
          ),
        ).enableMouseDrag(withScrollBar: true),
      ),
    );
  }

  void _shareLog() {
    Share.shareXFiles(
      [XFile(log.path)],
      text: basename(log.path),
      sharePositionOrigin: Rect.fromLTWH(0, 0, fullScreenWidth, screenHeight * 2 / 3),
    );
  }

  Future<void> _copyLog() async {
    if (isEmptyOrNull(logText)) {
      return;
    }
    await FlutterClipboard.copy(logText);
    toast('hasCopiedToClipboard'.tr);
  }
}

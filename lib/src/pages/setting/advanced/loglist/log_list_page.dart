import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/service/log.dart';
import 'package:jhentai/src/utils/byte_util.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:path/path.dart';

import '../../../../routes/routes.dart';
import '../../../../utils/route_util.dart';

class LogListPage extends StatefulWidget {
  const LogListPage({Key? key}) : super(key: key);

  @override
  _LogListPageState createState() => _LogListPageState();
}

class _LogListPageState extends State<LogListPage> {
  List<File> logs = [];

  ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    if (log.logDirPath != null) {
      Directory logDir = Directory(log.logDirPath!);
      if (logDir.existsSync()) {
        logs = logDir.listSync().whereType<File>().toList();
        logs.sort((a, b) => b.path.compareTo(a.path));
      }
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  String? _formatFileSize(File file) {
    try {
      return byte2String(file.lengthSync().toDouble());
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('logList'.tr)),
      body: Builder(
        builder: (context) => EHWheelSpeedController(
          controller: scrollController,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: logs.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.doc_text,
                              size: 44,
                              color: IOS27Palette.tertiaryLabel(context),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'noData'.tr,
                              style: TextStyle(
                                fontSize: 15,
                                color: IOS27Palette.secondaryLabel(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      controller: scrollController,
                      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                      children: [
                        IOS27GroupedSection(
                          dividerIndent: 58,
                          children: logs
                              .map(
                                (file) => IOS27NavigationTile(
                                  leading: const IOS27IconBadge(
                                    icon: CupertinoIcons.doc_text_fill,
                                    color: IOS27Palette.appleGray,
                                  ),
                                  title: basename(file.path),
                                  trailingText: _formatFileSize(file),
                                  onTap: () => toRoute(Routes.log, arguments: file),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ).enableMouseDrag(withScrollBar: true),
            ),
          ),
        ),
      ),
    );
  }
}

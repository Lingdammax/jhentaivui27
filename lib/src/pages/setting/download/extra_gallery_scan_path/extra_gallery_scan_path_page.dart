import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/setting/download_setting.dart';
import 'package:jhentai/src/utils/string_uril.dart';
import 'package:jhentai/src/widget/eh_alert_dialog.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../../service/log.dart';
import '../../../../utils/permission_util.dart';
import '../../../../utils/toast_util.dart';

class ExtraGalleryScanPathPage extends StatelessWidget {
  const ExtraGalleryScanPathPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text('extraGalleryScanPath'.tr),
        actions: [
          LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.add, size: 19),
            onPressed: _handleAddPath,
          ),
        ],
      ),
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
                  if (downloadSetting.extraGalleryScanPath.isEmpty)
                    IOS27GroupedSection(
                      dividerIndent: 58,
                      children: [
                        IOS27NavigationTile(
                          leading: const IOS27IconBadge(
                            icon: CupertinoIcons.folder_badge_plus,
                            color: IOS27Palette.appleBlueLight,
                          ),
                          title: 'extraGalleryScanPath'.tr,
                          subtitle: 'extraGalleryScanPathHint'.tr,
                          onTap: _handleAddPath,
                        ),
                      ],
                    )
                  else
                    IOS27GroupedSection(
                      dividerIndent: 58,
                      children: downloadSetting.extraGalleryScanPath
                          .map(
                            (path) => IOS27NavigationTile(
                              leading: const IOS27IconBadge(
                                icon: CupertinoIcons.folder_fill,
                                color: IOS27Palette.appleBlueLight,
                              ),
                              title: path,
                              showChevron: false,
                              trailing: Icon(
                                CupertinoIcons.trash,
                                size: 18,
                                color: IOS27Palette.appleRed(context),
                              ),
                              onTap: () => _handleDelete(path),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleAddPath() async {
    await requestStoragePermission();

    String? newPath;
    try {
      newPath = await FilePicker.platform.getDirectoryPath();
    } on Exception catch (e) {
      log.error('Pick extra path failed', e);
    }
    if (isEmptyOrNull(newPath)) {
      return;
    }

    /// check permission
    if (!checkPermissionForPath(newPath!)) {
      toast('invalidPath'.tr, isShort: false);
      return;
    }

    downloadSetting.addExtraGalleryScanPath(newPath);
  }

  Future<void> _handleDelete(String path) async {
    bool? result = await Get.dialog(EHDialog(title: '${'delete'.tr}?'));

    if (result == true) {
      downloadSetting.removeExtraGalleryScanPath(path);
    }
  }
}

import 'dart:io' as io;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/string_extension.dart';
import 'package:jhentai/src/service/local_gallery_service.dart';
import 'package:jhentai/src/setting/download_setting.dart';
import 'package:jhentai/src/setting/user_setting.dart';
import 'package:jhentai/src/utils/file_util.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/eh_wheel_speed_controller.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';
import 'package:path/path.dart';

import '../../../routes/routes.dart';
import '../../../service/archive_download_service.dart';
import '../../../service/gallery_download/gallery_download_service.dart';
import '../../../service/log.dart';
import '../../../utils/permission_util.dart';
import '../../../utils/route_util.dart';
import '../../../widget/eh_download_dialog.dart';

class SettingDownloadPage extends StatefulWidget {
  const SettingDownloadPage({Key? key}) : super(key: key);

  @override
  State<SettingDownloadPage> createState() => _SettingDownloadPageState();
}

class _SettingDownloadPageState extends State<SettingDownloadPage> {
  LoadingState changeDownloadPathState = LoadingState.idle;

  final ScrollController scrollController = ScrollController();

  @override
  void dispose() {
    super.dispose();
    scrollController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('downloadSetting'.tr)),
      body: Builder(
        builder: (context) => Obx(
          () => EHWheelSpeedController(
            controller: scrollController,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  controller: scrollController,
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + 10,
                    bottom: MediaQuery.paddingOf(context).bottom + 48,
                  ),
                  children: [
                    // Group 1: Storage Paths
                    IOS27GroupedSection(
                      children: [
                        _buildDownloadPath(),
                        if (!GetPlatform.isIOS) _buildResetDownloadPath(),
                        _buildExtraGalleryScanPath(),
                        if (GetPlatform.isDesktop) _buildSingleImageSavePath(),
                      ],
                    ),

                    // Group 2: Defaults & Groups
                    IOS27GroupedSection(
                      children: [
                        _buildDownloadOriginalImage(),
                        _buildDefaultGalleryGroup(context),
                        _buildPrioritizeRecentGalleryGroups(),
                        _buildDefaultArchiveGroup(context),
                      ],
                    ),

                    // Group 3: Gallery Download Concurrency & Speed
                    IOS27GroupedSection(
                      children: [
                        _buildDownloadConcurrency(),
                        _buildSpeedLimit(context),
                        _buildDownloadAllGalleriesOfSamePriority(),
                        _buildUseJH2UpdateGallery(),
                      ],
                    ),

                    // Group 4: Archive Download & Bot
                    IOS27GroupedSection(
                      children: [
                        _buildArchiveBotSettings(),
                        _buildArchiveDownloadIsolateCount(),
                        _buildManageArchiveDownloadConcurrency(),
                        _buildDeleteArchiveFileAfterDownload(),
                      ],
                    ),

                    // Group 5: Task Recovery
                    IOS27GroupedSection(
                      children: [
                        _buildRestore(),
                        _buildRestoreTasksAutomatically(),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadPath() {
    return GestureDetector(
      onLongPress: _handleChangeDownloadPath,
      child: IOS27NavigationTile(
        title: 'downloadPath'.tr,
        subtitle: downloadSetting.downloadPath.value.breakWord,
        showChevron: false,
        trailing: changeDownloadPathState == LoadingState.loading ? const CupertinoActivityIndicator() : null,
        onTap: () {
          if (!GetPlatform.isIOS) {
            toast('changeDownloadPathHint'.tr, isShort: false);
          }
        },
      ),
    );
  }

  Widget _buildResetDownloadPath() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: _handleResetDownloadPath,
      child: IOS27NavigationTile(
        title: 'resetDownloadPath'.tr,
        subtitle: 'longPress2Reset'.tr,
        showChevron: false,
      ),
    );
  }

  Widget _buildExtraGalleryScanPath() {
    return IOS27NavigationTile(
      title: 'extraGalleryScanPath'.tr,
      subtitle: 'extraGalleryScanPathHint'.tr,
      onTap: () => toRoute(Routes.extraGalleryScanPath),
    );
  }

  Widget _buildSingleImageSavePath() {
    return IOS27NavigationTile(
      title: 'singleImageSavePath'.tr,
      subtitle: downloadSetting.singleImageSavePath.value.breakWord,
      showChevron: !GetPlatform.isMacOS,
      onTap: GetPlatform.isMacOS ? null : _handleChangeSingleImageSavePath,
    );
  }

  Widget _buildDownloadOriginalImage() {
    return IOS27SwitchTile(
      title: 'downloadOriginalImageByDefault'.tr,
      value: downloadSetting.downloadOriginalImageByDefault.value,
      onChanged: (value) {
        if (!userSetting.hasLoggedIn()) {
          toast('needLoginToOperate'.tr);
          return;
        }
        downloadSetting.saveDownloadOriginalImageByDefault(value);
      },
    );
  }

  Widget _buildDefaultGalleryGroup(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        downloadSetting.saveDefaultGalleryGroup(null);
      },
      child: IOS27NavigationTile(
        title: 'defaultGalleryGroup'.tr,
        subtitle: 'longPress2Reset'.tr,
        trailingText: downloadSetting.defaultGalleryGroup.value,
        onTap: () async {
          ({String group, bool downloadOriginalImage})? result = await showDialog(
            context: context,
            builder: (_) => EHDownloadDialog(
              title: 'chooseGroup'.tr,
              currentGroup: downloadSetting.defaultGalleryGroup.value,
              candidates: galleryDownloadService.allGroups,
            ),
          );

          if (result != null) {
            downloadSetting.saveDefaultGalleryGroup(result.group);
          }
        },
      ),
    );
  }

  Widget _buildDefaultArchiveGroup(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        downloadSetting.saveDefaultArchiveGroup(null);
      },
      child: IOS27NavigationTile(
        title: 'defaultArchiveGroup'.tr,
        subtitle: 'longPress2Reset'.tr,
        trailingText: downloadSetting.defaultArchiveGroup.value,
        onTap: () async {
          ({String group, bool downloadOriginalImage})? result = await showDialog(
            context: context,
            builder: (_) => EHDownloadDialog(
              title: 'chooseGroup'.tr,
              currentGroup: downloadSetting.defaultArchiveGroup.value,
              candidates: archiveDownloadService.allGroups,
            ),
          );

          if (result != null) {
            downloadSetting.saveDefaultArchiveGroup(result.group);
          }
        },
      ),
    );
  }

  Widget _buildPrioritizeRecentGalleryGroups() {
    return IOS27SwitchTile(
      title: 'prioritizeRecentGalleryGroups'.tr,
      value: downloadSetting.prioritizeRecentGalleryGroups.value,
      onChanged: downloadSetting.savePrioritizeRecentGalleryGroups,
    );
  }

  Widget _buildDownloadConcurrency() {
    return IOS27PickerTile<int>(
      title: 'downloadTaskConcurrency'.tr,
      value: downloadSetting.downloadTaskConcurrency.value,
      onChanged: downloadSetting.saveDownloadTaskConcurrency,
      options: const [
        IOS27PickerOption(value: 2, label: '2'),
        IOS27PickerOption(value: 4, label: '4'),
        IOS27PickerOption(value: 6, label: '6'),
        IOS27PickerOption(value: 8, label: '8'),
        IOS27PickerOption(value: 10, label: '10'),
      ],
    );
  }

  Widget _buildArchiveBotSettings() {
    return IOS27NavigationTile(
      title: 'archiveBotSettings'.tr,
      subtitle: 'archiveBotSettingsHint'.tr,
      onTap: () => toRoute(Routes.archiveBotSettings),
    );
  }

  Widget _buildInlinePickerPill<T>(
    BuildContext context, {
    required T value,
    required List<IOS27PickerOption<T>> options,
    required ValueChanged<T> onChanged,
  }) {
    final Color accent = Theme.of(context).colorScheme.primary;
    String currentLabel = '';
    for (final IOS27PickerOption<T> option in options) {
      if (option.value == value) {
        currentLabel = option.label;
        break;
      }
    }

    return PopupMenuButton<int>(
      tooltip: '',
      elevation: 14,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: IOS27Palette.separator(context).withValues(alpha: 0.35),
          width: 0.5,
        ),
      ),
      color: IOS27Palette.elevatedSurface(context).withValues(alpha: 0.96),
      onSelected: (int index) {
        HapticFeedback.selectionClick();
        onChanged(options[index].value);
      },
      itemBuilder: (context) => [
        for (int i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 40,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: options[i].value == value ? Icon(CupertinoIcons.checkmark, size: 15, color: accent) : null,
                ),
                const SizedBox(width: 4),
                Text(
                  options[i].label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: options[i].value == value ? FontWeight.w600 : FontWeight.w400,
                    color: IOS27Palette.label(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: IOS27Palette.fill(context).withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              currentLabel,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: IOS27Palette.label(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              CupertinoIcons.chevron_up_chevron_down,
              size: 12,
              color: IOS27Palette.tertiaryLabel(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedLimit(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 34),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'speedLimit'.tr,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w400,
                      color: IOS27Palette.label(context),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'speedLimitHint'.tr,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: IOS27Palette.secondaryLabel(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              flex: 0,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  _buildInlinePickerPill<int>(
                    context,
                    value: downloadSetting.maximum.value,
                    onChanged: downloadSetting.saveMaximum,
                    options: const [
                      IOS27PickerOption(value: 1, label: '1'),
                      IOS27PickerOption(value: 2, label: '2'),
                      IOS27PickerOption(value: 3, label: '3'),
                      IOS27PickerOption(value: 5, label: '5'),
                      IOS27PickerOption(value: 10, label: '10'),
                      IOS27PickerOption(value: 99, label: '99'),
                    ],
                  ),
                  Text(
                    '${'images'.tr} ${'per'.tr}',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: IOS27Palette.secondaryLabel(context),
                    ),
                  ),
                  _buildInlinePickerPill<Duration>(
                    context,
                    value: downloadSetting.period.value,
                    onChanged: downloadSetting.savePeriod,
                    options: const [
                      IOS27PickerOption(value: Duration(seconds: 1), label: '1s'),
                      IOS27PickerOption(value: Duration(seconds: 2), label: '2s'),
                      IOS27PickerOption(value: Duration(seconds: 3), label: '3s'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadAllGalleriesOfSamePriority() {
    return IOS27SwitchTile(
      title: 'downloadAllGalleriesOfSamePriority'.tr,
      subtitle: '${'downloadAllGalleriesOfSamePriorityHint'.tr} | ${'needRestart'.tr}',
      value: downloadSetting.downloadAllGalleriesOfSamePriority.value,
      onChanged: downloadSetting.saveDownloadAllGalleriesOfSamePriority,
    );
  }

  Widget _buildUseJH2UpdateGallery() {
    return IOS27SwitchTile(
      title: 'useJH2UpdateGallery'.tr,
      value: downloadSetting.useJH2UpdateGallery.value,
      onChanged: downloadSetting.saveUseJH2UpdateGallery,
    );
  }

  Widget _buildArchiveDownloadIsolateCount() {
    return IOS27PickerTile<int>(
      title: 'archiveDownloadIsolateCount'.tr,
      subtitle: 'archiveDownloadIsolateCountHint'.tr,
      value: downloadSetting.archiveDownloadIsolateCount.value,
      onChanged: downloadSetting.saveArchiveDownloadIsolateCount,
      options: const [
        IOS27PickerOption(value: 1, label: '1'),
        IOS27PickerOption(value: 2, label: '2'),
        IOS27PickerOption(value: 3, label: '3'),
        IOS27PickerOption(value: 4, label: '4'),
        IOS27PickerOption(value: 5, label: '5'),
        IOS27PickerOption(value: 6, label: '6'),
        IOS27PickerOption(value: 7, label: '7'),
        IOS27PickerOption(value: 8, label: '8'),
        IOS27PickerOption(value: 9, label: '9'),
        IOS27PickerOption(value: 10, label: '10'),
      ],
    );
  }

  Widget _buildManageArchiveDownloadConcurrency() {
    return IOS27SwitchTile(
      title: 'manageArchiveDownloadConcurrency'.tr,
      subtitle: 'manageArchiveDownloadConcurrencyHint'.tr,
      value: downloadSetting.manageArchiveDownloadConcurrency.value,
      onChanged: downloadSetting.saveManageArchiveDownloadConcurrency,
    );
  }

  Widget _buildDeleteArchiveFileAfterDownload() {
    return IOS27SwitchTile(
      title: 'deleteArchiveFileAfterDownload'.tr,
      value: downloadSetting.deleteArchiveFileAfterDownload.value,
      onChanged: downloadSetting.saveDeleteArchiveFileAfterDownload,
    );
  }

  Widget _buildRestore() {
    return IOS27NavigationTile(
      title: 'restoreDownloadTasks'.tr,
      subtitle: 'restoreDownloadTasksHint'.tr,
      onTap: _restore,
    );
  }

  Widget _buildRestoreTasksAutomatically() {
    return IOS27SwitchTile(
      title: 'restoreTasksAutomatically'.tr,
      subtitle: 'restoreTasksAutomaticallyHint'.tr,
      value: downloadSetting.restoreTasksAutomatically.value,
      onChanged: downloadSetting.saveRestoreTasksAutomatically,
    );
  }

  Future<void> _handleChangeDownloadPath({String? newDownloadPath}) async {
    if (changeDownloadPathState == LoadingState.loading) {
      return;
    }

    if (GetPlatform.isIOS) {
      return;
    }

    await requestStoragePermission();

    String oldDownloadPath = downloadSetting.downloadPath.value;

    /// choose new download path
    try {
      newDownloadPath ??= await FilePicker.platform.getDirectoryPath();
    } on Exception catch (e) {
      log.error('Pick download path failed', e);
    }

    if (newDownloadPath == null || newDownloadPath == oldDownloadPath) {
      return;
    }

    /// check permission
    if (!checkPermissionForPath(newDownloadPath)) {
      toast('invalidPath'.tr, isShort: false);
      return;
    }

    setState(() => changeDownloadPathState = LoadingState.loading);

    try {
      await Future.wait([
        galleryDownloadService.pauseAllDownloadGallery(),
        archiveDownloadService.pauseAllDownloadArchive(),
      ]);

      try {
        await _copyOldFiles(oldDownloadPath, newDownloadPath);
      } on Exception catch (e) {
        log.error('Copy files failed!', e);
        log.uploadError(e, extraInfos: {'oldDownloadPath': oldDownloadPath, 'newDownloadPath': newDownloadPath});
        toast('internalError'.tr);
      }

      downloadSetting.saveDownloadPath(newDownloadPath);

      /// to be compatible with the previous version, update the database.
      await galleryDownloadService.updateImagePathAfterDownloadPathChanged();

      await localGalleryService.refreshLocalGalleries();
    } on Exception catch (e) {
      log.error('_handleChangeDownloadPath failed!', e);
      log.uploadError(e);
      toast('internalError'.tr);
    } finally {
      setState(() => changeDownloadPathState = LoadingState.idle);
    }
  }

  Future<void> _handleResetDownloadPath() {
    return _handleChangeDownloadPath(newDownloadPath: downloadSetting.defaultDownloadPath);
  }

  Future<void> _copyOldFiles(String oldDownloadPath, String newDownloadPath) async {
    io.Directory oldDownloadDir = io.Directory(oldDownloadPath);
    List<io.FileSystemEntity> oldEntities = oldDownloadDir.listSync(recursive: true);
    List<io.Directory> oldDirs = oldEntities.whereType<io.Directory>().toList();
    List<io.File> oldFiles = oldEntities.whereType<io.File>().toList();

    List<Future> futures = [];

    /// copy directories first
    for (io.Directory oldDir in oldDirs) {
      if (FileUtil.isJHenTaiGalleryDirectory(oldDir)) {
        io.Directory newDir = io.Directory(join(newDownloadPath, relative(oldDir.path, from: oldDownloadPath)));
        futures.add(newDir.create(recursive: true));
      }
    }
    await Future.wait(futures);
    futures.clear();

    /// then copy files
    for (io.File oldFile in oldFiles) {
      if (FileUtil.isJHenTaiFile(oldFile)) {
        futures.add(oldFile.copy(join(newDownloadPath, relative(oldFile.path, from: oldDownloadPath))));
      }
    }
    await Future.wait(futures);
  }

  Future<void> _handleChangeSingleImageSavePath() async {
    String oldPath = downloadSetting.singleImageSavePath.value;
    String? newPath;

    /// choose new path
    try {
      newPath = await FilePicker.platform.getDirectoryPath();
    } on Exception catch (e) {
      log.error('Pick single image save path failed', e);
    }

    if (newPath == null || newPath == oldPath) {
      return;
    }

    /// check permission
    if (!checkPermissionForPath(newPath)) {
      toast('invalidPath'.tr, isShort: false);
      return;
    }

    downloadSetting.saveSingleImageSavePath(newPath);
  }

  Future<void> _restore() async {
    log.info('Restore download task.');

    int restoredGalleryCount = await galleryDownloadService.restoreTasks();
    int restoredArchiveCount = await archiveDownloadService.restoreTasks();

    toast(
      '${'restoredGalleryCount'.tr}: $restoredGalleryCount\n${'restoredArchiveCount'.tr}: $restoredArchiveCount',
      isShort: false,
    );
  }
}

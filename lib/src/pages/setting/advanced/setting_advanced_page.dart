import 'dart:convert';
import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:extended_image/extended_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/model/config.dart';
import 'package:jhentai/src/network/eh_request.dart';
import 'package:jhentai/src/service/cloud_service.dart';
import 'package:jhentai/src/service/log.dart';
import 'package:jhentai/src/service/path_service.dart';
import 'package:jhentai/src/setting/advanced_setting.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';
import 'package:path/path.dart';

import '../../../config/ui_config.dart';
import '../../../enum/config_type_enum.dart';
import '../../../routes/routes.dart';
import '../../../service/isolate_service.dart';
import '../../../utils/byte_util.dart';
import '../../../utils/route_util.dart';
import '../../../widget/eh_config_type_select_dialog.dart';

class SettingAdvancedPage extends StatefulWidget {
  const SettingAdvancedPage({Key? key}) : super(key: key);

  @override
  _SettingAdvancedPageState createState() => _SettingAdvancedPageState();
}

class _SettingAdvancedPageState extends State<SettingAdvancedPage> {
  LoadingState _logLoadingState = LoadingState.idle;
  String _logSize = '...';

  LoadingState _imageCacheLoadingState = LoadingState.idle;
  String _imageCacheSize = '...';

  LoadingState _exportDataLoadingState = LoadingState.idle;
  LoadingState _importDataLoadingState = LoadingState.idle;

  @override
  void initState() {
    super.initState();

    _loadingLogSize();
    _getImagesCacheSize();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('advancedSetting'.tr)),
      body: Builder(
        builder: (context) => Obx(
          () => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                children: [
                  // Group 1: Logging
                  IOS27GroupedSection(
                    children: [
                      _buildEnableLogging(),
                      if (advancedSetting.enableLogging.isTrue) _buildRecordAllLogs().fadeIn(),
                      _buildOpenLogs(),
                    ],
                  ),

                  // Group 2: Cache & Storage Cleanup
                  IOS27GroupedSection(
                    children: [
                      _buildClearLogs(context),
                      _buildClearImageCache(context),
                      _buildClearNetworkCache(),
                    ],
                  ),

                  // Group 3: System & Features
                  IOS27GroupedSection(
                    children: [
                      if (GetPlatform.isDesktop) _buildSuperResolution(),
                      _buildCheckUpdate(),
                      _buildCheckClipboard(),
                      if (GetPlatform.isAndroid) _buildVerifyAppLinks(),
                      if (GetPlatform.isAndroid) _buildRefreshRate(),
                      _buildInNoImageMode(),
                    ],
                  ),

                  // Group 4: Import & Export
                  IOS27GroupedSection(
                    children: [
                      _buildImportData(context),
                      _buildExportData(context),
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

  Widget _buildEnableLogging() {
    return IOS27SwitchTile(
      title: 'enableLogging'.tr,
      subtitle: 'needRestart'.tr,
      value: advancedSetting.enableLogging.value,
      onChanged: advancedSetting.saveEnableLogging,
    );
  }

  Widget _buildRecordAllLogs() {
    return IOS27SwitchTile(
      title: 'enableVerboseLogging'.tr,
      subtitle: 'needRestart'.tr,
      value: advancedSetting.enableVerboseLogging.value,
      onChanged: advancedSetting.saveEnableVerboseLogging,
    );
  }

  Widget _buildOpenLogs() {
    return IOS27NavigationTile(
      title: 'openLog'.tr,
      onTap: () => toRoute(Routes.logList),
    );
  }

  Widget _buildClearLogs(BuildContext context) {
    return _IOS27LongPressTile(
      title: 'clearLogs'.tr,
      subtitle: 'longPress2Clear'.tr,
      trailing: LoadingStateIndicator(
        loadingState: _logLoadingState,
        indicatorRadius: 9,
        useCupertinoIndicator: true,
        successWidgetBuilder: () => Text(
          _logSize,
          style: TextStyle(
            fontSize: 14,
            color: UIConfig.resumePauseButtonColor(context),
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        errorWidgetBuilder: () => GestureDetector(
          onTap: _loadingLogSize,
          child: Icon(
            CupertinoIcons.refresh,
            size: 18,
            color: UIConfig.loadingStateIndicatorButtonColor(context),
          ),
        ),
      ),
      onLongPress: _clearAndLoadingLogSize,
    );
  }

  Widget _buildClearImageCache(BuildContext context) {
    return _IOS27LongPressTile(
      title: 'clearImagesCache'.tr,
      subtitle: 'longPress2Clear'.tr,
      trailing: LoadingStateIndicator(
        loadingState: _imageCacheLoadingState,
        indicatorRadius: 9,
        useCupertinoIndicator: true,
        successWidgetBuilder: () => Text(
          _imageCacheSize,
          style: TextStyle(
            fontSize: 14,
            color: UIConfig.resumePauseButtonColor(context),
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        errorWidgetBuilder: () => GestureDetector(
          onTap: _getImagesCacheSize,
          child: Icon(
            CupertinoIcons.refresh,
            size: 18,
            color: UIConfig.loadingStateIndicatorButtonColor(context),
          ),
        ),
      ),
      onLongPress: _clearAndLoadingImageCacheSize,
    );
  }

  Widget _buildClearNetworkCache() {
    return _IOS27LongPressTile(
      title: 'clearPageCache'.tr,
      subtitle: 'longPress2Clear'.tr,
      onLongPress: () async {
        await ehRequest.removeAllCache();
        toast('clearSuccess'.tr, isCenter: false);
      },
    );
  }

  Widget _buildSuperResolution() {
    return IOS27NavigationTile(
      title: 'superResolution'.tr,
      onTap: () => toRoute(Routes.superResolution),
    );
  }

  Widget _buildCheckUpdate() {
    return IOS27SwitchTile(
      title: 'checkUpdateAfterLaunchingApp'.tr,
      value: advancedSetting.enableCheckUpdate.value,
      onChanged: advancedSetting.saveEnableCheckUpdate,
    );
  }

  Widget _buildCheckClipboard() {
    return IOS27SwitchTile(
      title: 'checkClipboard'.tr,
      value: advancedSetting.enableCheckClipboard.value,
      onChanged: advancedSetting.saveEnableCheckClipboard,
    );
  }

  Widget _buildVerifyAppLinks() {
    return IOS27NavigationTile(
      title: 'verityAppLinks4Android12'.tr,
      subtitle: 'verityAppLinks4Android12Hint'.tr,
      onTap: () async {
        try {
          await const AndroidIntent(
            action: 'android.settings.APP_OPEN_BY_DEFAULT_SETTINGS',
            data: 'package:top.jtmonster.jhentai',
          ).launch();
        } on Exception catch (e) {
          log.error(e);
          log.uploadError(e);
          toast('error'.tr);
        }
      },
    );
  }

  Widget _buildRefreshRate() {
    return IOS27NavigationTile(
      title: 'refreshRate'.tr,
      onTap: () => toRoute(Routes.settingFrameRate),
    );
  }

  Widget _buildInNoImageMode() {
    return IOS27SwitchTile(
      title: 'noImageMode'.tr,
      value: advancedSetting.inNoImageMode.value,
      onChanged: advancedSetting.saveInNoImageMode,
    );
  }

  Widget _buildImportData(BuildContext context) {
    return IOS27NavigationTile(
      title: 'importData'.tr,
      showChevron: false,
      trailing: LoadingStateIndicator(
        loadingState: _importDataLoadingState,
        indicatorRadius: 9,
        idleWidgetBuilder: () => Icon(
          CupertinoIcons.chevron_forward,
          size: 16,
          color: IOS27Palette.tertiaryLabel(context),
        ),
        successWidgetSameWithIdle: true,
        useCupertinoIndicator: true,
        errorWidgetSameWithIdle: true,
      ),
      onTap: () => _importData(context),
    );
  }

  Widget _buildExportData(BuildContext context) {
    return IOS27NavigationTile(
      title: 'exportData'.tr,
      showChevron: false,
      trailing: LoadingStateIndicator(
        loadingState: _exportDataLoadingState,
        indicatorRadius: 9,
        idleWidgetBuilder: () => Icon(
          CupertinoIcons.chevron_forward,
          size: 16,
          color: IOS27Palette.tertiaryLabel(context),
        ),
        successWidgetSameWithIdle: true,
        useCupertinoIndicator: true,
        errorWidgetSameWithIdle: true,
      ),
      onTap: () => _exportData(context),
    );
  }

  Future<void> _loadingLogSize() async {
    if (_logLoadingState == LoadingState.loading) {
      return;
    }

    setStateSafely(() => _logLoadingState = LoadingState.loading);

    try {
      _logSize = await log.getSize();
    } catch (e) {
      log.error('loading log size error', e);
      _logSize = '-1B';
      setStateSafely(() => _logLoadingState = LoadingState.error);
      return;
    }

    setStateSafely(() => _logLoadingState = LoadingState.success);
  }

  Future<void> _clearAndLoadingLogSize() async {
    if (_logLoadingState == LoadingState.loading) {
      return;
    }

    await log.clear();
    await _loadingLogSize();

    toast('clearSuccess'.tr, isCenter: false);
  }

  Future<void> _getImagesCacheSize() async {
    if (_imageCacheLoadingState == LoadingState.loading) {
      return;
    }

    setStateSafely(() => _imageCacheLoadingState = LoadingState.loading);

    try {
      _imageCacheSize = await compute(
        (dirPath) {
          Directory cacheImagesDirectory = Directory(dirPath);

          int totalBytes;
          if (!cacheImagesDirectory.existsSync()) {
            totalBytes = 0;
          } else {
            totalBytes = cacheImagesDirectory
                .listSync()
                .fold<int>(0, (previousValue, element) => previousValue += (element as File).lengthSync());
          }

          return byte2String(totalBytes.toDouble());
        },
        join(pathService.tempDir.path, cacheImageFolderName),
      );
    } catch (e) {
      log.error(e);
      _imageCacheSize = '-1B';
      setStateSafely(() => _imageCacheLoadingState = LoadingState.error);
      return;
    }

    setStateSafely(() => _imageCacheLoadingState = LoadingState.success);
  }

  Future<void> _clearAndLoadingImageCacheSize() async {
    if (_imageCacheLoadingState == LoadingState.loading) {
      return;
    }

    await clearDiskCachedImages();
    await _getImagesCacheSize();

    toast('clearSuccess'.tr, isCenter: false);
  }

  Future<void> _importData(BuildContext context) async {
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        allowCompression: false,
        compressionQuality: 0,
      );
    } on Exception catch (e) {
      log.error('Pick import data file failed', e);
      return;
    }

    if (result == null) {
      return;
    }

    if (_importDataLoadingState == LoadingState.loading) {
      return;
    }

    log.info('Import data from ${result.files.first.path}');
    setStateSafely(() => _importDataLoadingState = LoadingState.loading);

    File file = File(result.files.first.path!);
    String string = await file.readAsString();

    try {
      List list = await isolateService.jsonDecodeAsync(string);
      List<CloudConfig> configs = list.map((e) => CloudConfig.fromJson(e)).toList();
      for (CloudConfig config in configs) {
        await cloudConfigService.importConfig(config);
      }

      toast('success'.tr);
      setStateSafely(() => _importDataLoadingState = LoadingState.success);
    } catch (e, s) {
      log.error('Import data failed', e, s);
      toast('internalError'.tr);
      setStateSafely(() => _importDataLoadingState = LoadingState.error);
      return;
    }
  }

  Future<void> _exportData(BuildContext context) async {
    List<CloudConfigTypeEnum>? result = await showDialog(
      context: context,
      builder: (_) => EHConfigTypeSelectDialog(title: 'selectExportItems'.tr),
    );
    if (result?.isEmpty ?? true) {
      return;
    }

    String fileName = '${CloudConfigService.configFileName}-${DateFormat('yyyyMMddHHmmss').format(DateTime.now())}.json';
    if (GetPlatform.isMobile) {
      return _exportDataMobile(fileName, result);
    } else {
      return _exportDataDesktop(fileName, result);
    }
  }

  Future<void> _exportDataMobile(String fileName, List<CloudConfigTypeEnum>? result) async {
    if (_exportDataLoadingState == LoadingState.loading) {
      return;
    }
    setStateSafely(() => _exportDataLoadingState = LoadingState.loading);

    List<CloudConfig> uploadConfigs = [];
    for (CloudConfigTypeEnum type in result!) {
      CloudConfig? config = await cloudConfigService.getLocalConfig(type);
      if (config != null) {
        uploadConfigs.add(config);
      }
    }

    try {
      String? savedPath = await FilePicker.platform.saveFile(
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(await isolateService.jsonEncodeAsync(uploadConfigs)),
        lockParentWindow: true,
      );
      if (savedPath != null) {
        log.info('Export data to $savedPath success');
        toast('success'.tr);
        setStateSafely(() => _exportDataLoadingState = LoadingState.success);
      } else {
        setStateSafely(() => _exportDataLoadingState = LoadingState.idle);
      }
    } on Exception catch (e) {
      log.error('Export data failed', e);
      toast('internalError'.tr);
      setStateSafely(() => _exportDataLoadingState = LoadingState.error);
    }
  }

  Future<void> _exportDataDesktop(String fileName, List<CloudConfigTypeEnum>? result) async {
    if (_exportDataLoadingState == LoadingState.loading) {
      return;
    }
    setStateSafely(() => _exportDataLoadingState = LoadingState.loading);

    String? savedPath;
    try {
      savedPath = await FilePicker.platform.saveFile(
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['json'],
        lockParentWindow: true,
      );
    } on Exception catch (e) {
      log.error('Select save path for exporting data failed', e);
      toast('internalError'.tr);
      setStateSafely(() => _exportDataLoadingState = LoadingState.error);
      return;
    }

    if (savedPath == null) {
      setStateSafely(() => _exportDataLoadingState = LoadingState.idle);
      return;
    }

    List<CloudConfig> uploadConfigs = [];
    for (CloudConfigTypeEnum type in result!) {
      CloudConfig? config = await cloudConfigService.getLocalConfig(type);
      if (config != null) {
        uploadConfigs.add(config);
      }
    }

    File file = File(savedPath);
    try {
      if (await file.exists()) {
        await file.create(recursive: true);
      }
      await file.writeAsString(await isolateService.jsonEncodeAsync(uploadConfigs));
      log.info('Export data to $savedPath success');
      toast('success'.tr);
      setStateSafely(() => _exportDataLoadingState = LoadingState.success);
    } on Exception catch (e) {
      log.error('Export data failed', e);
      toast('internalError'.tr);
      setStateSafely(() => _exportDataLoadingState = LoadingState.error);
      file.delete().ignore();
    }
  }
}

class _IOS27LongPressTile extends StatefulWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onLongPress;

  const _IOS27LongPressTile({
    required this.title,
    this.subtitle,
    this.trailing,
    required this.onLongPress,
  });

  @override
  State<_IOS27LongPressTile> createState() => _IOS27LongPressTileState();
}

class _IOS27LongPressTileState extends State<_IOS27LongPressTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color bgColor = _pressed
        ? (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05))
        : Colors.transparent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onLongPress: () {
          setState(() => _pressed = false);
          HapticFeedback.mediumImpact();
          widget.onLongPress();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: bgColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                        color: IOS27Palette.label(context),
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: IOS27Palette.secondaryLabel(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 12),
                widget.trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

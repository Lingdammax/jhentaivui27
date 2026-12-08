import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/setting/preference_setting.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../../../service/log.dart';
import '../../../../service/super_resolution_service.dart';
import '../../../../setting/super_resolution_setting.dart';
import '../../../../widget/loading_state_indicator.dart';

class SettingSuperResolutionPage extends StatelessWidget {
  const SettingSuperResolutionPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text('superResolution'.tr),
        actions: [
          LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.question, size: 18),
            onPressed: () => launchUrlString(
              preferenceSetting.locale.value.languageCode == 'zh'
                  ? 'https://github.com/jiangtian616/JHenTai/wiki/%E5%9B%BE%E7%89%87%E8%B6%85%E5%88%86%E8%BE%A8%E7%8E%87%E6%94%BE%E5%A4%A7%E4%BD%BF%E7%94%A8%E6%96%B9%E6%B3%95'
                  : preferenceSetting.locale.value.languageCode == 'ko'
                      ? 'https://github.com/jiangtian616/JHenTai/wiki/AI-%EC%B4%88%EA%B3%A0%ED%99%94%EC%A7%88-%EC%9D%B4%EB%AF%B8%EC%A7%80-%EC%82%AC%EC%9A%A9-%EB%B0%A9%EB%B2%95'
                      : 'https://github.com/jiangtian616/JHenTai/wiki/AI-Image-Super-Resolution-Usage',
            ),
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
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                children: [
                  IOS27GroupedSection(
                    children: [
                      _buildModelDirectoryPath(),
                      _buildModelType(),
                      _buildModelDownload(context),
                    ],
                  ),
                  IOS27GroupedSection(
                    children: [
                      _buildGpuId(),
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

  Widget _buildModelDirectoryPath() {
    return IOS27NavigationTile(
      title: 'modelDirectoryPath'.tr,
      subtitle: superResolutionSetting.modelDirectoryPath.value ?? '',
      onTap: () async {
        String? result;
        try {
          result = await FilePicker.platform.getDirectoryPath();
        } on Exception catch (e) {
          log.error('Pick executable file path failed', e);
          log.uploadError(e);
          toast('internalError'.tr);
        }

        if (result == null) {
          return;
        }

        superResolutionSetting.saveModelDirectoryPath(result);
      },
    );
  }

  Widget _buildModelType() {
    return IOS27PickerTile<ModelType>(
      title: 'modelType'.tr,
      value: superResolutionSetting.model.value,
      onChanged: superResolutionSetting.saveModel,
      options: [
        IOS27PickerOption(value: ModelType.CUGAN, label: ModelType.CUGAN.subType),
        IOS27PickerOption(value: ModelType.ESRGAN, label: ModelType.ESRGAN.subType),
        IOS27PickerOption(value: ModelType.ESRGAN_ANIME, label: ModelType.ESRGAN_ANIME.subType),
      ],
    );
  }

  Widget _buildModelDownload(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return GetBuilder<SuperResolutionService>(
      id: SuperResolutionService.downloadId,
      builder: (superResolutionService) {
        final bool isLoading = superResolutionService.downloadState == LoadingState.loading;
        final bool isSuccess = superResolutionService.downloadState == LoadingState.success;
        final String subtitle = isLoading
            ? '${'downloading'.tr} ${superResolutionService.downloadProgress}'
            : isSuccess
                ? 'downloaded'.tr
                : superResolutionSetting.model.value.subType;

        return IOS27NavigationTile(
          title: 'download'.tr,
          subtitle: subtitle,
          showChevron: false,
          trailing: isLoading
              ? const CupertinoActivityIndicator(radius: 9)
              : Icon(
                  isSuccess ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.cloud_download,
                  size: 21,
                  color: isSuccess ? IOS27Palette.appleGreen(context) : accent,
                ),
          onTap: isLoading
              ? null
              : () {
                  if (superResolutionService.downloadState == LoadingState.loading) {
                    return;
                  }
                  superResolutionService.downloadModelFile(superResolutionSetting.model.value);
                },
        );
      },
    );
  }

  Widget _buildGpuId() {
    return IOS27PickerTile<int>(
      title: 'GPU-id',
      value: superResolutionSetting.gpuId.value,
      onChanged: superResolutionSetting.saveGpuId,
      options: const [
        IOS27PickerOption(value: -1, label: '-1'),
        IOS27PickerOption(value: 0, label: '0'),
        IOS27PickerOption(value: 1, label: '1'),
        IOS27PickerOption(value: 2, label: '2'),
        IOS27PickerOption(value: 3, label: '3'),
        IOS27PickerOption(value: 4, label: '4'),
        IOS27PickerOption(value: 5, label: '5'),
        IOS27PickerOption(value: 6, label: '6'),
        IOS27PickerOption(value: 7, label: '7'),
      ],
    );
  }
}

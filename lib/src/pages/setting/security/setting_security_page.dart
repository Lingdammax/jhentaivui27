import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/setting/security_setting.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/eh_app_password_setting_dialog.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

class SettingSecurityPage extends StatelessWidget {
  const SettingSecurityPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('securitySetting'.tr)),
      body: Builder(
        builder: (context) => Obx(
          () => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                children: [
                  // Group 1: App Lock & Authentication
                  IOS27GroupedSection(
                    dividerIndent: 58,
                    children: [
                      _buildEnablePasswordAuth(),
                      if (securitySetting.supportBiometricAuth) _buildEnableBiometricAuth(),
                      if (GetPlatform.isMobile) _buildEnableAuthOnResume(),
                    ],
                  ),

                  // Group 2: Privacy Protection
                  IOS27GroupedSection(
                    dividerIndent: 58,
                    children: [
                      if (GetPlatform.isMobile) _buildEnableBlurBackgroundApp(),
                      if (GetPlatform.isAndroid) _buildHideImagesInAlbum(),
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

  Widget _buildEnableBlurBackgroundApp() {
    return IOS27SwitchTile(
      leading: const IOS27IconBadge(
        icon: CupertinoIcons.eye_slash_fill,
        color: IOS27Palette.appleIndigo,
      ),
      title: 'enableBlurBackgroundApp'.tr,
      value: securitySetting.enableBlur.value,
      onChanged: securitySetting.saveEnableBlur,
    );
  }

  Widget _buildEnablePasswordAuth() {
    return IOS27SwitchTile(
      leading: const IOS27IconBadge(
        icon: CupertinoIcons.lock_fill,
        color: IOS27Palette.appleBlueLight,
      ),
      title: 'enablePasswordAuth'.tr,
      value: securitySetting.enablePasswordAuth.value,
      onChanged: (value) async {
        if (value) {
          String? password = await Get.dialog(const EHAppPasswordSettingDialog());

          if (password != null) {
            securitySetting.savePassword(password);
            toast('success'.tr);
          } else {
            return;
          }
        }

        securitySetting.saveEnablePasswordAuth(value);
      },
    );
  }

  Widget _buildEnableBiometricAuth() {
    return IOS27SwitchTile(
      leading: const IOS27IconBadge(
        icon: CupertinoIcons.viewfinder,
        color: IOS27Palette.appleGreenLight,
      ),
      title: 'enableBiometricAuth'.tr,
      value: securitySetting.enableBiometricAuth.value,
      onChanged: securitySetting.saveEnableBiometricAuth,
    );
  }

  Widget _buildEnableAuthOnResume() {
    return IOS27SwitchTile(
      leading: const IOS27IconBadge(
        icon: CupertinoIcons.arrow_2_circlepath,
        color: IOS27Palette.appleOrange,
      ),
      title: 'enableAuthOnResume'.tr,
      subtitle: 'enableAuthOnResumeHints'.tr,
      value: securitySetting.enableAuthOnResume.value,
      onChanged: securitySetting.saveEnableAuthOnResume,
    );
  }

  Widget _buildHideImagesInAlbum() {
    return IOS27SwitchTile(
      leading: const IOS27IconBadge(
        icon: CupertinoIcons.photo_fill_on_rectangle_fill,
        color: IOS27Palette.applePurple,
      ),
      title: 'hideImagesInAlbum'.tr,
      value: securitySetting.hideImagesInAlbum.value,
      onChanged: securitySetting.saveHideImagesInAlbum,
    );
  }
}

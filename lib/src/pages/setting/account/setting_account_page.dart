import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/setting/user_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import '../../../routes/routes.dart';
import '../../../utils/route_util.dart';
import '../../../network/eh_request.dart';
import '../../../widget/eh_alert_dialog.dart';

class SettingAccountPage extends StatelessWidget {
  const SettingAccountPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('accountSetting'.tr)),
      body: Builder(
        builder: (context) => SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Obx(
                () => ListView(
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                  children: [
                    if (!userSetting.hasLoggedIn())
                      IOS27GroupedSection(
                        children: [
                          IOS27NavigationTile(
                            leading: const IOS27IconBadge(icon: CupertinoIcons.person_crop_circle_fill, color: IOS27Palette.appleBlueLight),
                            title: 'login'.tr,
                            onTap: () => toRoute(Routes.login),
                          ),
                        ],
                      ),
                    if (userSetting.hasLoggedIn()) ...[
                      IOS27GroupedSection(
                        children: [
                          IOS27NavigationTile(
                            leading: const IOS27IconBadge(icon: CupertinoIcons.person_crop_circle_fill, color: IOS27Palette.appleBlueLight),
                            title: '${'youHaveLoggedInAs'.tr}${userSetting.nickName.value ?? userSetting.userName.value!}',
                            showChevron: false,
                            trailing: Icon(CupertinoIcons.square_arrow_right, size: 20, color: IOS27Palette.appleRed(context)),
                            onTap: () async {
                              bool? result = await Get.dialog(EHDialog(title: '${'logout'.tr} ?'));
                              if (result == true) {
                                await ehRequest.requestLogout();
                              }
                            },
                          ),
                          IOS27NavigationTile(
                            leading: const IOS27IconBadge(icon: CupertinoIcons.doc_text_fill, color: IOS27Palette.appleOrange),
                            title: 'showCookie'.tr,
                            onTap: () => toRoute(Routes.cookie),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

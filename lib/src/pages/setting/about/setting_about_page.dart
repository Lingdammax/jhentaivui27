import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';

class SettingAboutPage extends StatefulWidget {
  const SettingAboutPage({Key? key}) : super(key: key);

  @override
  _SettingAboutPageState createState() => _SettingAboutPageState();
}

class _SettingAboutPageState extends State<SettingAboutPage> {
  String appName = '';
  String packageName = '';
  String version = '';
  String buildNumber = '';
  String author = '酱天小禽兽(JTMonster)';
  String telegram = 'https://t.me/+PindoE9yvIpmOWI9';
  String gitRepo = 'https://github.com/jiangtian616/JHenTai';
  String helpPage = 'https://github.com/jiangtian616/JHenTai/wiki';

  @override
  void initState() {
    PackageInfo.fromPlatform().then((packageInfo) {
      if (!mounted) {
        return;
      }
      setState(() {
        appName = packageInfo.appName;
        packageName = packageInfo.packageName;
        version = packageInfo.version;
        buildNumber = packageInfo.buildNumber;
      });
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final String displayVersion = version.isEmpty ? '1.0.0' : version + (buildNumber.isEmpty ? '' : '+$buildNumber');

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: const LiquidGlassAppBar(title: Text('JHenTai')),
      body: Builder(
        builder: (context) => SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 16, bottom: 48),
                children: [
                  Center(
                    child: Column(
                      children: [
                        LiquidGlassContainer(
                          width: 78,
                          height: 78,
                          borderRadius: 22,
                          blurSigma: 22,
                          refraction: 12,
                          chromatic: 1.5,
                          alignment: Alignment.center,
                          child: Text(
                            'J',
                            style: TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                              color: accent,
                              height: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'JHenTai',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.4, color: IOS27Palette.label(context)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'iOS 27 Liquid Glass Edition · v$displayVersion',
                          style: TextStyle(fontSize: 13, color: IOS27Palette.secondaryLabel(context)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  IOS27GroupedSection(
                    children: [
                      IOS27NavigationTile(
                        title: 'version'.tr,
                        trailingText: displayVersion,
                        showChevron: false,
                      ),
                      IOS27NavigationTile(
                        title: 'author'.tr,
                        trailingText: author,
                        showChevron: false,
                      ),
                    ],
                  ),
                  IOS27GroupedSection(
                    children: [
                      IOS27NavigationTile(
                        leading: const IOS27IconBadge(icon: CupertinoIcons.chevron_left_slash_chevron_right, color: IOS27Palette.appleGray),
                        title: 'Github',
                        subtitle: gitRepo,
                        onTap: () => launchUrlString(gitRepo, mode: LaunchMode.externalApplication),
                      ),
                      IOS27NavigationTile(
                        leading: const IOS27IconBadge(icon: CupertinoIcons.paperplane_fill, color: IOS27Palette.appleBlueLight),
                        title: 'Telegram(Chinese Mainly)',
                        subtitle: '${'telegramHint'.tr}\n$telegram',
                        onTap: () => launchUrlString(telegram, mode: LaunchMode.externalApplication),
                      ),
                      IOS27NavigationTile(
                        leading: const IOS27IconBadge(icon: CupertinoIcons.question_circle_fill, color: IOS27Palette.appleIndigo),
                        title: 'Q&A'.tr,
                        subtitle: helpPage,
                        onTap: () => launchUrlString(helpPage, mode: LaunchMode.externalApplication),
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
}

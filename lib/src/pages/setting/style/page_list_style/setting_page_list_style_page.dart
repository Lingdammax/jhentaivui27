import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../../routes/routes.dart';
import '../../../../setting/style_setting.dart';

class SettingPageListStylePage extends StatelessWidget {
  SettingPageListStylePage({Key? key}) : super(key: key);

  final List<PageListStyleItem> items = [
    PageListStyleItem(name: 'home'.tr, route: Routes.gallery, show: () => styleSetting.isInDesktopLayout),
    PageListStyleItem(name: 'home'.tr, route: Routes.dashboard, show: () => styleSetting.isInMobileLayout || styleSetting.isInTabletLayout),
    PageListStyleItem(name: 'search'.tr, route: Routes.desktopSearch, show: () => styleSetting.isInDesktopLayout),
    PageListStyleItem(name: 'search'.tr, route: Routes.mobileV2Search, show: () => styleSetting.isInMobileLayout || styleSetting.isInTabletLayout),
    PageListStyleItem(name: 'popular'.tr, route: Routes.popular, show: () => true),
    PageListStyleItem(name: 'ranklist'.tr, route: Routes.ranklist, show: () => true),
    PageListStyleItem(name: 'favorite'.tr, route: Routes.favorite, show: () => true),
    PageListStyleItem(name: 'watched'.tr, route: Routes.watched, show: () => true),
    PageListStyleItem(name: 'history'.tr, route: Routes.history, show: () => true),
  ];

  List<IOS27PickerOption<ListMode?>> _listModeOptions() => [
        IOS27PickerOption(value: null, label: 'global'.tr),
        IOS27PickerOption(value: ListMode.flat, label: 'flat'.tr),
        IOS27PickerOption(value: ListMode.flatWithoutTags, label: 'flatWithoutTags'.tr),
        IOS27PickerOption(value: ListMode.listWithTags, label: 'listWithTags'.tr),
        IOS27PickerOption(value: ListMode.listWithoutTags, label: 'listWithoutTags'.tr),
        IOS27PickerOption(value: ListMode.waterfallFlowSmall, label: 'waterfallFlowSmall'.tr),
        IOS27PickerOption(value: ListMode.waterfallFlowMedium, label: 'waterfallFlowMedium'.tr),
        IOS27PickerOption(value: ListMode.waterfallFlowBig, label: 'waterfallFlowBig'.tr),
      ];

  @override
  Widget build(BuildContext context) {
    final List<IOS27PickerOption<ListMode?>> options = _listModeOptions();
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(title: Text('pageListStyle'.tr)),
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
                    IOS27GroupedSection(
                      children: items
                          .where((item) => item.show())
                          .map(
                            (item) => IOS27PickerTile<ListMode?>(
                              title: item.name,
                              value: styleSetting.pageListMode[item.route],
                              onChanged: (value) => styleSetting.savePageListMode(item.route, value),
                              options: options,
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
      ),
    );
  }
}

class PageListStyleItem {
  final String name;
  final String route;
  final ValueGetter<bool> show;

  const PageListStyleItem({required this.name, required this.route, required this.show});
}

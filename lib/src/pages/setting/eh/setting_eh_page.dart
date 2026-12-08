import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/consts/eh_consts.dart';
import 'package:jhentai/src/extension/dio_exception_extension.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/network/eh_request.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/setting/site_setting.dart';
import 'package:jhentai/src/setting/user_setting.dart';
import 'package:jhentai/src/utils/cookie_util.dart';
import 'package:jhentai/src/utils/eh_spider_parser.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';
import 'package:retry/retry.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../../exception/eh_site_exception.dart';
import '../../../model/profile.dart';
import '../../../service/log.dart';
import '../../../setting/eh_setting.dart';
import '../../../utils/route_util.dart';
import '../../../utils/snack_util.dart';

class SettingEHPage extends StatefulWidget {
  const SettingEHPage({Key? key}) : super(key: key);

  @override
  State<SettingEHPage> createState() => _SettingEHPageState();
}

class _SettingEHPageState extends State<SettingEHPage> {
  bool isDonator = false;
  int? currentConsumption;
  int? totalLimit;
  int? resetCost;

  LoadingState imageLimitLoadingState = LoadingState.idle;
  LoadingState resetLimitLoadingState = LoadingState.idle;

  String credit = '';
  String gp = '';
  String hath = '';
  LoadingState assetsLoadingState = LoadingState.idle;

  List<Profile> profiles = [];
  LoadingState profileLoadingState = LoadingState.idle;

  @override
  void initState() {
    super.initState();
    fetchDataFromHomePage();
    _loadProfile();
    getAssets();
  }

  @override
  Widget build(BuildContext context) {
    if (!userSetting.hasLoggedIn()) {
      return const SizedBox();
    }
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text('ehSetting'.tr),
        actions: [
          LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.refresh, size: 17),
            onPressed: () {
              fetchDataFromHomePage();
              _loadProfile();
              getAssets();
            },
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
                  // Group 1: Site & Profile
                  IOS27GroupedSection(
                    children: [
                      _buildSiteSegmentControl(context),
                      if (ehSetting.site.value != 'EH') _buildRedirect2EH(),
                      _buildProfile(),
                      _buildSiteSetting(),
                    ],
                  ),

                  // Group 2: Image Limits & Assets
                  IOS27GroupedSection(
                    children: [
                      _buildImageLimit(context),
                      _buildAssets(),
                    ],
                  ),

                  // Group 3: My Tags
                  IOS27GroupedSection(
                    children: [
                      _buildMyTags(),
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

  Widget _buildSiteSegmentControl(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        ehSetting.saveSite(ehSetting.site.value == 'EH' ? 'EX' : 'EH');
        _loadProfile();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'site'.tr,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w400,
                    color: IOS27Palette.label(context),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              CupertinoSlidingSegmentedControl<String>(
                groupValue: ehSetting.site.value,
                backgroundColor: IOS27Palette.fill(context),
                thumbColor: IOS27Palette.elevatedSurface(context),
                children: {
                  'EH': Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'E-Hentai',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: ehSetting.site.value == 'EH' ? FontWeight.w600 : FontWeight.w400,
                        color: IOS27Palette.label(context),
                      ),
                    ),
                  ),
                  'EX': Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'EXHentai',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: ehSetting.site.value == 'EX' ? FontWeight.w600 : FontWeight.w400,
                        color: IOS27Palette.label(context),
                      ),
                    ),
                  ),
                },
                onValueChanged: (value) {
                  HapticFeedback.selectionClick();
                  ehSetting.saveSite(value ?? 'EH');
                  _loadProfile();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRedirect2EH() {
    return IOS27SwitchTile(
      title: 'redirect2Eh'.tr,
      subtitle: 'redirect2EhHint'.tr,
      value: ehSetting.redirect2Eh.value,
      onChanged: ehSetting.saveRedirect2Eh,
    ).fadeIn();
  }

  Widget _buildProfile() {
    if (profileLoadingState == LoadingState.success && profiles.isNotEmpty) {
      final int number = profiles.firstWhere((p) => p.selected, orElse: () => profiles.first).number;
      return IOS27PickerTile<int>(
        title: 'profileSetting'.tr,
        subtitle: 'resetIfSwitchSite'.tr,
        value: number,
        onChanged: (int newValue) {
          ehRequest.storeEHCookies([Cookie('sp', newValue.toString())]);
          setStateSafely(() {
            for (Profile value in profiles) {
              value.selected = value.number == newValue;
            }
          });
        },
        options: profiles.map((p) => IOS27PickerOption<int>(value: p.number, label: p.name)).toList(),
      );
    }

    return IOS27NavigationTile(
      title: 'profileSetting'.tr,
      subtitle: 'resetIfSwitchSite'.tr,
      onTap: _loadProfile,
      trailing: LoadingStateIndicator(
        useCupertinoIndicator: true,
        loadingState: profileLoadingState,
        indicatorRadius: 10,
        idleWidgetBuilder: () => const SizedBox.shrink(),
        errorWidgetSameWithIdle: true,
      ),
    );
  }

  Widget _buildSiteSetting() {
    return IOS27NavigationTile(
      title: 'siteSetting'.tr,
      subtitle: 'siteSettingHint'.tr,
      onTap: () async {
        if (GetPlatform.isDesktop) {
          launchUrlString(EHConsts.EUconfig);
          return;
        }

        await toRoute(
          Routes.webview,
          arguments: {
            'title': 'siteSetting'.tr,
            'url': EHConsts.EUconfig,
            'cookies': CookieUtil.parse2String(ehRequest.cookies),
          },
        );

        siteSetting.fetchDataFromEH();
      },
    );
  }

  Widget _buildImageLimit(BuildContext context) {
    final String? subtitle = imageLimitLoadingState == LoadingState.success
        ? (isDonator ? '${'resetCost'.tr} $resetCost GP' : 'isNotDonator'.tr)
        : null;

    return GestureDetector(
      onLongPress: resetLimit,
      child: IOS27NavigationTile(
        title: 'imageLimits'.tr,
        subtitle: subtitle,
        onTap: fetchDataFromHomePage,
        trailing: resetLimitLoadingState == LoadingState.loading
            ? const CupertinoActivityIndicator(radius: 10)
            : LoadingStateIndicator(
                useCupertinoIndicator: true,
                loadingState: imageLimitLoadingState,
                indicatorRadius: 10,
                idleWidgetBuilder: () => const SizedBox.shrink(),
                errorWidgetSameWithIdle: true,
                successWidgetBuilder: () => isDonator
                    ? Text(
                        '$currentConsumption / $totalLimit',
                        style: TextStyle(
                          fontSize: 14.5,
                          color: IOS27Palette.secondaryLabel(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ).fadeIn()
                    : const SizedBox.shrink(),
              ),
      ),
    );
  }

  Widget _buildAssets() {
    final String? subtitle = assetsLoadingState == LoadingState.success
        ? 'GP: $gp    Credits: $credit    Hath: $hath'
        : null;

    return IOS27NavigationTile(
      title: 'assets'.tr,
      subtitle: subtitle,
      onTap: getAssets,
      trailing: LoadingStateIndicator(
        useCupertinoIndicator: true,
        loadingState: assetsLoadingState,
        indicatorRadius: 10,
        idleWidgetBuilder: () => const SizedBox.shrink(),
        errorWidgetSameWithIdle: true,
      ),
    );
  }

  Widget _buildMyTags() {
    return IOS27NavigationTile(
      title: 'myTags'.tr,
      subtitle: 'myTagsHint'.tr,
      onTap: () => toRoute(Routes.tagSets),
    );
  }

  Future<void> fetchDataFromHomePage() async {
    if (imageLimitLoadingState == LoadingState.loading) {
      return;
    }
    if (!userSetting.hasLoggedIn()) {
      return;
    }

    log.debug('Fetch image quota');

    setStateSafely(() {
      imageLimitLoadingState = LoadingState.loading;
    });

    ({bool isDonator, int? currentConsumption, int? totalLimit, int? resetCost}) result;
    try {
      result = await retry(
        () async {
          return ehRequest.requestHomePage(parser: EHSpiderParser.homePage2ImageLimit);
        },
        retryIf: (e) => e is DioException,
        maxAttempts: 3,
      );
    } on DioException catch (e) {
      log.error('Fetch image quota failed', e.errorMsg);
      snack('fetchImageQuotaFailed'.tr, e.errorMsg ?? '', isShort: false);
      setStateSafely(() {
        imageLimitLoadingState = LoadingState.error;
      });
      return;
    } on EHSiteException catch (e) {
      log.error('Fetch image quota failed', e.message);
      snack('fetchImageQuotaFailed'.tr, e.message, isShort: false);
      setStateSafely(() {
        imageLimitLoadingState = LoadingState.error;
      });
      return;
    } catch (e) {
      log.error('Fetch image quota failed', e);
      snack('fetchImageQuotaFailed'.tr, e.toString(), isShort: false);
      setStateSafely(() {
        imageLimitLoadingState = LoadingState.error;
      });
      return;
    }

    log.debug('Fetch image quota success');

    setStateSafely(() {
      isDonator = result.isDonator;
      currentConsumption = result.currentConsumption;
      totalLimit = result.totalLimit;
      resetCost = result.resetCost;
      imageLimitLoadingState = LoadingState.success;
    });
  }

  Future<void> getAssets() async {
    if (assetsLoadingState == LoadingState.loading) {
      return;
    }

    setStateSafely(() {
      assetsLoadingState = LoadingState.loading;
    });

    log.debug('Get eh assets from exchange page');

    // Start both requests concurrently
    Future<Map<String, String>> gpCreditFuture = ehRequest.requestExchangePage(parser: EHSpiderParser.exchangePage2Assets);
    Future<String?> hathFuture = ehRequest.requestHathPage(parser: EHSpiderParser.hathPage2Hath);

    Map<String, String>? assets;
    try {
      assets = await gpCreditFuture;
    } on DioException catch (e) {
      log.error('Get eh assets failed', e.errorMsg);
    } on EHSiteException catch (e) {
      log.error('Get eh assets failed', e.message);
    } catch (e) {
      log.error('Get eh assets failed', e);
    }

    setStateSafely(() {
      gp = assets?['gp'] ?? '-1';
      credit = assets?['credit'] ?? '-1';
    });

    String? h;
    try {
      h = await hathFuture;
    } on DioException catch (e) {
      log.error('Get hath failed', e.errorMsg);
    } on EHSiteException catch (e) {
      log.error('Get hath failed', e.message);
    } catch (e) {
      log.error('Get hath failed', e);
    }

    setStateSafely(() {
      hath = h ?? '-1';
    });

    setStateSafely(() {
      assetsLoadingState = LoadingState.success;
    });
  }

  Future<void> _loadProfile() async {
    if (profileLoadingState == LoadingState.loading) {
      return;
    }

    setStateSafely(() {
      profileLoadingState = LoadingState.loading;
    });

    log.debug('Load profile');

    try {
      var settings = await retry(
        () => ehRequest.requestSettingPage(EHSpiderParser.settingPage2SiteSetting),
        retryIf: (e) => e is DioException,
        maxAttempts: 3,
      );
      profiles = settings.profiles;
    } on DioException catch (e) {
      log.error('Load profile fail', e.errorMsg);
      snack('loadProfileFailed'.tr, e.errorMsg ?? '', isShort: false);
      setStateSafely(() {
        profileLoadingState = LoadingState.error;
      });
      return;
    } on EHSiteException catch (e) {
      log.error('Load profile fail', e.message);
      snack('loadProfileFailed'.tr, e.message, isShort: false);
      setStateSafely(() {
        profileLoadingState = LoadingState.error;
      });
      return;
    } catch (e) {
      log.error('Load profile fail', e.toString());
      setStateSafely(() {
        profileLoadingState = LoadingState.error;
      });
      return;
    }

    setStateSafely(() {
      profileLoadingState = LoadingState.success;
    });
  }

  Future<void> resetLimit() async {
    if (resetLimitLoadingState == LoadingState.loading) {
      return;
    }

    setStateSafely(() {
      resetLimitLoadingState = LoadingState.loading;
    });

    try {
      await ehRequest.requestResetImageLimit();
    } on DioException catch (e) {
      log.error('Reset image quota failed', e.errorMsg);
      snack('Reset image quota failed'.tr, e.errorMsg ?? '', isShort: false);
      setStateSafely(() {
        resetLimitLoadingState = LoadingState.error;
      });
      return;
    } on EHSiteException catch (e) {
      log.error('Reset image quota failed', e.message);
      snack('Reset image quota failed'.tr, e.message, isShort: false);
      setStateSafely(() {
        resetLimitLoadingState = LoadingState.error;
      });
      return;
    }

    setStateSafely(() {
      resetLimitLoadingState = LoadingState.success;
    });

    fetchDataFromHomePage();
    getAssets();
  }
}

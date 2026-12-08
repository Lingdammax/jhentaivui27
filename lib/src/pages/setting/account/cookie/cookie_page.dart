import 'dart:io';

import 'package:clipboard/clipboard.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get_rx/get_rx.dart';
import 'package:get/get_utils/get_utils.dart';
import 'package:jhentai/src/consts/eh_consts.dart';
import 'package:jhentai/src/extension/dio_exception_extension.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/network/eh_request.dart';
import 'package:jhentai/src/setting/user_setting.dart';
import 'package:jhentai/src/utils/cookie_util.dart';
import 'package:jhentai/src/utils/snack_util.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';

import '../../../../exception/eh_site_exception.dart';
import '../../../../network/eh_ip_provider.dart';
import '../../../../network/eh_timeout_translator.dart';
import '../../../../service/log.dart';
import '../../../../setting/network_setting.dart';

class CookiePage extends StatefulWidget {
  const CookiePage({super.key});

  @override
  State<CookiePage> createState() => _CookiePageState();
}

class _CookiePageState extends State<CookiePage> {
  Dio? _dio;
  LoadingState _refreshIgneousState = LoadingState.idle;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text('accountSetting'.tr),
        actions: [
          LiquidGlassIconButton(
            size: 36,
            icon: const Icon(CupertinoIcons.doc_on_doc, size: 18),
            onPressed: _copyCookies,
          ),
        ],
      ),
      body: Builder(
        builder: (context) => SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 48),
                children: [
                  IOS27GroupedSection(
                    children: ehRequest.cookies
                        .map(
                          (cookie) => IOS27NavigationTile(
                            title: cookie.name,
                            subtitle: cookie.value,
                            showChevron: false,
                            trailing: cookie.name == EHConsts.igneousCookieName
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      LoadingStateIndicator(
                                        loadingState: _refreshIgneousState,
                                        loadingWidgetBuilder: () => const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 8),
                                          child: CupertinoActivityIndicator(radius: 9),
                                        ),
                                        idleWidgetBuilder: () => CupertinoButton(
                                          padding: const EdgeInsets.all(6),
                                          minimumSize: const Size(32, 32),
                                          onPressed: _refreshIgneousCookie,
                                          child: Icon(CupertinoIcons.refresh, size: 18, color: accent),
                                        ),
                                        successWidgetSameWithIdle: true,
                                        errorWidgetSameWithIdle: true,
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(CupertinoIcons.doc_on_doc, size: 16, color: IOS27Palette.tertiaryLabel(context)),
                                    ],
                                  )
                                : Icon(CupertinoIcons.doc_on_doc, size: 16, color: IOS27Palette.tertiaryLabel(context)),
                            onTap: () => _copyCookie(cookie),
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

  Future<void> _copyCookie(Cookie cookie) async {
    await FlutterClipboard.copy(CookieUtil.parse2String([cookie]));
    toast('hasCopiedToClipboard'.tr);
  }

  Future<void> _copyCookies() async {
    await FlutterClipboard.copy(
      CookieUtil.parse2String(
        ehRequest.cookies
            .where(
              (cookie) => cookie.name == 'ipb_member_id' || cookie.name == 'ipb_pass_hash' || cookie.name == 'igneous',
            )
            .toList(),
      ),
    );
    toast('hasCopiedToClipboard'.tr);
  }

  Future<void> _refreshIgneousCookie() async {
    if (!userSetting.hasLoggedIn()) {
      return;
    }

    await _initDio();

    if (_refreshIgneousState == LoadingState.loading) {
      return;
    }

    setStateSafely(() {
      _refreshIgneousState = LoadingState.loading;
    });

    try {
      Response response = await _dio!.request(
        EHConsts.EXIndex,
        options: Options(headers: {
          'cookie': CookieUtil.parse2String(
            [
              Cookie('ipb_member_id', userSetting.ipbMemberId.value.toString()),
              Cookie('ipb_pass_hash', userSetting.ipbPassHash.value!),
            ],
          )
        }),
      );

      log.info('Refresh igneous cookie, set-cookie: ${response.headers.value('set-cookie')}');

      List<String>? cookiePairs = response.headers.value('set-cookie')?.split(';');
      if (cookiePairs == null) {
        snack('refreshIgneousFailed'.tr, 'Sad panda');
        setStateSafely(() {
          _refreshIgneousState = LoadingState.error;
        });
        return;
      }

      for (String cookiePair in cookiePairs) {
        String name = cookiePair.split('=')[0];
        String value = cookiePair.split('=')[1];
        if (name != EHConsts.igneousCookieName) {
          continue;
        }

        if (value == 'mystery') {
          snack('refreshIgneousFailed'.tr, 'Sad panda');
          setStateSafely(() {
            _refreshIgneousState = LoadingState.error;
          });
          return;
        }

        ehRequest.storeEHCookies([Cookie(name, value)]);
        toast('success'.tr);
        setStateSafely(() {
          _refreshIgneousState = LoadingState.success;
        });
        return;
      }

      snack('refreshIgneousFailed'.tr, 'Sad panda');
      setStateSafely(() {
        _refreshIgneousState = LoadingState.error;
      });
      return;
    } on DioException catch (e) {
      log.error('Refresh igneous failed: ${e.errorMsg}');
      snack('refreshIgneousFailed'.tr, e.errorMsg ?? '');
      setStateSafely(() {
        _refreshIgneousState = LoadingState.error;
      });
      return;
    } on EHSiteException catch (e) {
      log.error('Refresh igneous failed: ${e.message}');
      snack('refreshIgneousFailed'.tr, e.message);
      setStateSafely(() {
        _refreshIgneousState = LoadingState.error;
      });
      return;
    } catch (e) {
      log.error('Refresh igneous failed: $e');
      snack('refreshIgneousFailed'.tr, e.toString());
      setStateSafely(() {
        _refreshIgneousState = LoadingState.error;
      });
      return;
    }
  }

  Future<void> _initDio() async {
    if (_dio != null) {
      return;
    }

    _dio = Dio(BaseOptions(
      connectTimeout: Duration(milliseconds: networkSetting.connectTimeout.value),
      receiveTimeout: Duration(milliseconds: networkSetting.receiveTimeout.value),
    ));

    EHIpProvider _ehIpProvider = RoundRobinIpProvider(NetworkSetting.host2IPs);

    _dio!.interceptors.add(InterceptorsWrapper(
      onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
        if (networkSetting.enableDomainFronting.isFalse) {
          handler.next(options);
          return;
        }

        String rawPath = options.path;
        String host = options.uri.host;
        if (!_ehIpProvider.supports(host)) {
          handler.next(options);
          return;
        }

        String ip = _ehIpProvider.nextIP(host);
        handler.next(options.copyWith(
          path: rawPath.replaceFirst(host, ip),
          headers: {...options.headers, 'host': host},
          extra: options.extra..[EHRequest.domainFrontingExtraKey] = {'host': host, 'ip': ip},
        ));
      },
      onError: (DioException e, ErrorInterceptorHandler handler) {
        if (!e.requestOptions.extra.containsKey(EHRequest.domainFrontingExtraKey)) {
          handler.next(e);
          return;
        }

        if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.badResponse || e.type == DioExceptionType.connectionError) {
          String host = e.requestOptions.extra[EHRequest.domainFrontingExtraKey]['host'];
          String ip = e.requestOptions.extra[EHRequest.domainFrontingExtraKey]['ip'];
          _ehIpProvider.addUnavailableIp(host, ip);
          log.info('Refresh igneous, add unavailable host-ip: $host-$ip');
        }

        handler.next(e);
      },
    ));

    _dio!.interceptors.add(EHTimeoutTranslator());
  }
}

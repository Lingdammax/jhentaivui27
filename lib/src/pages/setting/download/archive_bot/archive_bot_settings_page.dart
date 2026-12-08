import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/dio_exception_extension.dart';
import 'package:jhentai/src/extension/widget_extension.dart';
import 'package:jhentai/src/network/archive_bot_request.dart';
import 'package:jhentai/src/service/log.dart';
import 'package:jhentai/src/setting/archive_bot_setting.dart';
import 'package:jhentai/src/utils/snack_util.dart';
import 'package:jhentai/src/widget/eh_archive_bot_setting_dialog.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';

import '../../../../model/archive_bot_response/archive_bot_response.dart';

class ArchiveBotSettingsPage extends StatefulWidget {
  const ArchiveBotSettingsPage({Key? key}) : super(key: key);

  @override
  State<ArchiveBotSettingsPage> createState() => _ArchiveBotSettingsPageState();
}

class _ArchiveBotSettingsPageState extends State<ArchiveBotSettingsPage> {
  LoadingState _balanceState = LoadingState.idle;
  LoadingState _checkinState = LoadingState.idle;

  final RxnInt _balance = RxnInt(null);

  @override
  void initState() {
    super.initState();

    if (archiveBotSetting.isReady) {
      _checkBalance();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text('archiveBotSettings'.tr),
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
                  IOS27GroupedSection(
                    children: [
                      _buildApiKeySetting(),
                      if (archiveBotSetting.isReady) _buildBalance(context),
                      if (archiveBotSetting.isReady && archiveBotSetting.botType.value.supportsCheckIn)
                        _buildCheckin(context),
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

  Widget _buildApiKeySetting() {
    return IOS27NavigationTile(
      title: 'apiSetting'.tr,
      subtitle: archiveBotSetting.apiKey.value == null ? 'apiKeyHint'.tr : archiveBotSetting.apiKey.value.toString(),
      onTap: _showApiKeyDialog,
    );
  }

  Widget _buildBalance(BuildContext context) {
    return IOS27NavigationTile(
      title: 'currentBalance'.tr,
      showChevron: false,
      trailing: LoadingStateIndicator(
        loadingState: _balanceState,
        useCupertinoIndicator: true,
        indicatorRadius: 10,
        idleWidgetBuilder: () => Icon(
          CupertinoIcons.refresh,
          size: 18,
          color: IOS27Palette.secondaryLabel(context),
        ),
        successWidgetBuilder: () => Text(
          _balance.value == null ? '' : '${_balance.value} GP',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: IOS27Palette.secondaryLabel(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        errorWidgetBuilder: () => Icon(
          CupertinoIcons.exclamationmark_circle,
          size: 20,
          color: IOS27Palette.appleRed(context),
        ),
      ),
      onTap: _checkBalance,
    );
  }

  Widget _buildCheckin(BuildContext context) {
    return IOS27NavigationTile(
      title: 'dailyCheckin'.tr,
      showChevron: false,
      trailing: LoadingStateIndicator(
        loadingState: _checkinState,
        useCupertinoIndicator: true,
        indicatorRadius: 10,
        idleWidgetBuilder: () => Icon(
          CupertinoIcons.chevron_forward,
          size: 16,
          color: IOS27Palette.tertiaryLabel(context),
        ),
        successWidgetBuilder: () => Icon(
          CupertinoIcons.checkmark_circle_fill,
          size: 20,
          color: IOS27Palette.appleGreen(context),
        ),
        errorWidgetBuilder: () => Icon(
          CupertinoIcons.exclamationmark_circle,
          size: 20,
          color: IOS27Palette.appleRed(context),
        ),
      ),
      onTap: _checkin,
    );
  }

  Future<void> _showApiKeyDialog() async {
    bool? result = await showDialog(
      context: context,
      builder: (_) => EHArchiveBotSettingDialog(
        botType: archiveBotSetting.botType.value,
        apiAddress: archiveBotSetting.apiAddress.value,
        apiKey: archiveBotSetting.apiKey.value,
      ),
    );

    if (result == true) {
      setStateSafely(_checkBalance);
    }
  }

  Future<void> _checkBalance() async {
    if (_balanceState == LoadingState.loading) {
      return;
    }
    if (!archiveBotSetting.isReady) {
      return;
    }

    setStateSafely(() => _balanceState = LoadingState.loading);

    try {
      ArchiveBotResponse response = await archiveBotRequest.requestBalance(
        botType: archiveBotSetting.botType.value,
        apiAddress: archiveBotSetting.apiAddress.value!,
        apiKey: archiveBotSetting.apiKey.value!,
      );
      log.info('Check balance response: $response');

      if (response.isSuccess) {
        setStateSafely(() {
          _balanceState = LoadingState.success;
          _balance.value = archiveBotSetting.botType.value.parseBalance(response.data).gp;
        });
      } else {
        snack('checkBalanceFailed'.tr, response.errorMessage);
        setStateSafely(() => _balanceState = LoadingState.error);
      }
    } on DioException catch (e) {
      log.error('Failed to check balance', e.errorMsg, e.stackTrace);
      snack('checkBalanceFailed'.tr, e.errorMsg ?? '');
      setStateSafely(() => _balanceState = LoadingState.error);
    } catch (e) {
      log.error('Failed to check balance', e.toString(), StackTrace.current);
      snack('checkBalanceFailed'.tr, e.toString());
      setStateSafely(() => _balanceState = LoadingState.error);
    }
  }

  Future<void> _checkin() async {
    if (_checkinState == LoadingState.loading) {
      return;
    }
    if (!archiveBotSetting.isReady) {
      return;
    }
    if (!archiveBotSetting.botType.value.supportsCheckIn) {
      return;
    }

    setStateSafely(() => _checkinState = LoadingState.loading);

    try {
      ArchiveBotResponse response = await archiveBotRequest.requestCheckIn(
        botType: archiveBotSetting.botType.value,
        apiAddress: archiveBotSetting.apiAddress.value!,
        apiKey: archiveBotSetting.apiKey.value!,
      );
      log.info('Checkin response: $response');
      if (response.isSuccess) {
        final checkInVO = archiveBotSetting.botType.value.parseCheckIn(response.data);
        setStateSafely(() {
          _checkinState = LoadingState.success;
          _balance.value = checkInVO.currentGP;
        });
        snack('checkInSuccess'.tr, 'checkInSuccessHint'.trArgs([checkInVO.getGP.toString(), checkInVO.currentGP.toString()]));
      } else {
        snack('checkInFailed'.tr, response.errorMessage);
        setStateSafely(() => _checkinState = LoadingState.error);
      }
    } on DioException catch (e) {
      log.error('Failed to checkin', e.errorMsg, e.stackTrace);
      snack('checkInFailed'.tr, e.errorMsg ?? '');
      setStateSafely(() => _checkinState = LoadingState.error);
    } catch (e) {
      log.error('Failed to checkin', e.toString(), StackTrace.current);
      snack('checkInFailed'.tr, e.toString());
      setStateSafely(() => _checkinState = LoadingState.error);
    }
  }
}

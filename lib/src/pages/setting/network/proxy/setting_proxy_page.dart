import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/utils/toast_util.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import '../../../../setting/network_setting.dart';

class SettingProxyPage extends StatefulWidget {
  const SettingProxyPage({Key? key}) : super(key: key);

  @override
  State<SettingProxyPage> createState() => _SettingProxyPageState();
}

class _SettingProxyPageState extends State<SettingProxyPage> {
  JProxyType proxyType = networkSetting.proxyType.value;
  String proxyAddress = networkSetting.proxyAddress.value;
  String? proxyUsername = networkSetting.proxyUsername.value;
  String? proxyPassword = networkSetting.proxyPassword.value;

  late final TextEditingController _addressController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(text: proxyAddress);
    _usernameController = TextEditingController(text: proxyUsername ?? '');
    _passwordController = TextEditingController(text: proxyPassword ?? '');
  }

  @override
  void dispose() {
    _addressController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _saveProxy() {
    networkSetting.saveProxy(proxyType, proxyAddress, proxyUsername, proxyPassword);
    toast('success'.tr);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text('proxySetting'.tr),
        actions: [
          LiquidGlassIconButton(
            size: 36,
            icon: Icon(
              CupertinoIcons.checkmark,
              size: 19,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: _saveProxy,
          ),
        ],
      ),
      body: Builder(
        builder: (context) => Obx(
          () {
            final bool enabled =
                networkSetting.proxyType.value != JProxyType.system && networkSetting.proxyType.value != JProxyType.direct;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + 10,
                    bottom: MediaQuery.paddingOf(context).bottom + 48,
                  ),
                  children: [
                    // Group 1: Proxy Type
                    IOS27GroupedSection(
                      children: [
                        _buildProxyType(),
                      ],
                    ),

                    // Group 2: Server & Credentials
                    IOS27GroupedSection(
                      children: [
                        _buildProxyInputRow(
                          context,
                          title: 'address'.tr,
                          controller: _addressController,
                          enabled: enabled,
                          onChanged: (String value) => proxyAddress = value,
                        ),
                        _buildProxyInputRow(
                          context,
                          title: 'userName'.tr,
                          controller: _usernameController,
                          enabled: enabled,
                          onChanged: (String value) => proxyUsername = value,
                        ),
                        _buildProxyInputRow(
                          context,
                          title: 'password'.tr,
                          controller: _passwordController,
                          enabled: enabled,
                          obscureText: true,
                          onChanged: (String value) => proxyPassword = value,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProxyType() {
    return IOS27PickerTile<JProxyType>(
      title: 'proxyType'.tr,
      value: networkSetting.proxyType.value,
      onChanged: (JProxyType value) {
        proxyType = value;
        networkSetting.saveProxy(proxyType, proxyAddress, proxyUsername, proxyPassword);
      },
      options: [
        IOS27PickerOption(value: JProxyType.system, label: 'systemProxy'.tr),
        IOS27PickerOption(value: JProxyType.http, label: 'httpProxy'.tr),
        IOS27PickerOption(value: JProxyType.socks5, label: 'socks5Proxy'.tr),
        IOS27PickerOption(value: JProxyType.socks4, label: 'socks4Proxy'.tr),
        IOS27PickerOption(value: JProxyType.direct, label: 'directProxy'.tr),
      ],
    );
  }

  Widget _buildProxyInputRow(
    BuildContext context, {
    required String title,
    required TextEditingController controller,
    required bool enabled,
    required ValueChanged<String> onChanged,
    bool obscureText = false,
  }) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w400,
                  color: enabled ? IOS27Palette.label(context) : IOS27Palette.tertiaryLabel(context),
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 190,
              child: TextField(
                controller: controller,
                enabled: enabled,
                obscureText: obscureText,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 14.5,
                  color: enabled ? IOS27Palette.label(context) : IOS27Palette.tertiaryLabel(context),
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: IOS27Palette.fill(context).withValues(alpha: enabled ? 0.65 : 0.35),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: accent, width: 1.2),
                  ),
                ),
                onChanged: onChanged,
                onSubmitted: (_) => _saveProxy(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

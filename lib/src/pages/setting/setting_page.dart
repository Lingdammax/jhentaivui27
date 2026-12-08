import 'dart:async';

import 'package:extended_image/extended_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/pages/home_page.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/setting/style_setting.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import '../../setting/user_setting.dart';
import '../../utils/route_util.dart';
import '../layout/mobile_v2/notification/tap_menu_button_notification.dart';

class SettingPage extends StatefulWidget {
  final bool showMenuButton;

  const SettingPage({Key? key, this.showMenuButton = false}) : super(key: key);

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  String? _selectedRoute;
  Timer? _routeSyncTimer;
  DateTime? _lastOpenedAt;

  @override
  void initState() {
    super.initState();
    _selectedRoute = styleSetting.isInMobileLayout ? null : _resolveTopSettingRoute(rightRouting.current);
    _routeSyncTimer = Timer.periodic(const Duration(milliseconds: 180), (_) => _syncRightRoute());
  }

  @override
  void dispose() {
    _routeSyncTimer?.cancel();
    super.dispose();
  }

  String? _resolveTopSettingRoute(String? route) {
    if (route == null || route.isEmpty || route == Routes.blank) {
      return null;
    }
    final String path = route.split('?').first;
    if (path == Routes.archiveBotSettings) {
      return Routes.settingDownload;
    }
    if (!path.startsWith(Routes.settingPrefix)) {
      return null;
    }
    final int secondSlash = path.indexOf('/', 1);
    return secondSlash == -1 ? path : path.substring(0, secondSlash);
  }

  void _syncRightRoute() {
    if (!mounted) {
      return;
    }
    if (styleSetting.isInMobileLayout) {
      if (_selectedRoute != null) {
        setState(() => _selectedRoute = null);
      }
      return;
    }

    final String current = rightRouting.current;
    if (current == Routes.blank &&
        _lastOpenedAt != null &&
        DateTime.now().difference(_lastOpenedAt!) < const Duration(milliseconds: 260)) {
      // toRoute briefly pops right navigator to Routes.blank before pushing on the next frame
      return;
    }

    final String? synced = _resolveTopSettingRoute(current);
    if (synced != _selectedRoute) {
      setState(() => _selectedRoute = synced);
    }
  }

  void _openSetting(String suffix) {
    final String route = Routes.settingPrefix + suffix;
    if (!styleSetting.isInMobileLayout) {
      _lastOpenedAt = DateTime.now();
      setState(() => _selectedRoute = route);
    }
    toRoute(route);
  }

  bool _isSelected(String suffix) => !styleSetting.isInMobileLayout && _selectedRoute == Routes.settingPrefix + suffix;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        automaticallyImplyLeading: !widget.showMenuButton && styleSetting.isInMobileLayout,
        title: Text('setting'.tr),
        leading: widget.showMenuButton
            ? LiquidGlassIconButton(
                size: 36,
                icon: const Icon(CupertinoIcons.sidebar_left, size: 18),
                onPressed: () => TapMenuButtonNotification().dispatch(context),
              )
            : null,
      ),
      body: Builder(
        builder: (context) => Obx(
          () => ListView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 108),
            children: [
              IOS27GroupedSection(
                dividerIndent: 58,
                children: [
                  _ProfileAccountCardTile(
                    loggedIn: userSetting.hasLoggedIn(),
                    avatarUrl: userSetting.avatarImgUrl.value,
                    title: userSetting.hasLoggedIn()
                        ? (userSetting.nickName.value ?? userSetting.userName.value ?? 'account'.tr)
                        : 'tap2Login'.tr,
                    subtitle: userSetting.hasLoggedIn() ? 'E-Hentai / ExHentai' : 'accountSetting'.tr,
                    selected: _isSelected('account'),
                    onTap: () => _openSetting('account'),
                  ),
                  if (userSetting.hasLoggedIn())
                    IOS27NavigationTile(
                      leading: const IOS27IconBadge(icon: CupertinoIcons.smiley_fill, color: IOS27Palette.appleOrange),
                      title: 'EH'.tr,
                      selected: _isSelected('EH'),
                      onTap: () => _openSetting('EH'),
                    ),
                ],
              ),
              IOS27GroupedSection(
                dividerIndent: 58,
                children: [
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.paintbrush_fill, color: IOS27Palette.appleIndigo),
                    title: 'style'.tr,
                    selected: _isSelected('style'),
                    onTap: () => _openSetting('style'),
                  ),
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.book_fill, color: IOS27Palette.appleBlueLight),
                    title: 'read'.tr,
                    selected: _isSelected('read'),
                    onTap: () => _openSetting('read'),
                  ),
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.star_fill, color: IOS27Palette.applePink),
                    title: 'preference'.tr,
                    selected: _isSelected('preference'),
                    onTap: () => _openSetting('preference'),
                  ),
                ],
              ),
              IOS27GroupedSection(
                dividerIndent: 58,
                children: [
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.wifi, color: IOS27Palette.appleGreenLight),
                    title: 'network'.tr,
                    selected: _isSelected('network'),
                    onTap: () => _openSetting('network'),
                  ),
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.arrow_down_circle_fill, color: IOS27Palette.appleTeal),
                    title: 'download'.tr,
                    selected: _isSelected('download'),
                    onTap: () => _openSetting('download'),
                  ),
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.bolt_fill, color: IOS27Palette.appleOrange),
                    title: 'performance'.tr,
                    selected: _isSelected('performance'),
                    onTap: () => _openSetting('performance'),
                  ),
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.arrow_up_arrow_down, color: IOS27Palette.applePurple),
                    title: 'mouseWheel'.tr,
                    selected: _isSelected('mouse_wheel'),
                    onTap: () => _openSetting('mouse_wheel'),
                  ),
                ],
              ),
              IOS27GroupedSection(
                dividerIndent: 58,
                children: [
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.gear_alt_fill, color: IOS27Palette.appleGray),
                    title: 'advanced'.tr,
                    selected: _isSelected('advanced'),
                    onTap: () => _openSetting('advanced'),
                  ),
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.lock_shield_fill, color: IOS27Palette.appleGreenLight),
                    title: 'security'.tr,
                    selected: _isSelected('security'),
                    onTap: () => _openSetting('security'),
                  ),
                  IOS27NavigationTile(
                    leading: const IOS27IconBadge(icon: CupertinoIcons.info_circle_fill, color: IOS27Palette.appleBlueDark),
                    title: 'about'.tr,
                    selected: _isSelected('about'),
                    onTap: () => _openSetting('about'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAccountCardTile extends StatefulWidget {
  final bool loggedIn;
  final String? avatarUrl;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ProfileAccountCardTile({
    required this.loggedIn,
    required this.avatarUrl,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_ProfileAccountCardTile> createState() => _ProfileAccountCardTileState();
}

class _ProfileAccountCardTileState extends State<_ProfileAccountCardTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final bool hasAvatar = widget.loggedIn && widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty;

    Color bgColor = Colors.transparent;
    if (widget.selected) {
      bgColor = accent;
    } else if (_pressed) {
      bgColor = isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05);
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: bgColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: CircleAvatar(
                  radius: 27,
                  backgroundColor: widget.selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : IOS27Palette.appleBlueLight.withValues(alpha: isDark ? 0.22 : 0.14),
                  foregroundImage: hasAvatar ? ExtendedNetworkImageProvider(widget.avatarUrl!, cache: true) : null,
                  onForegroundImageError: hasAvatar ? (_, __) {} : null,
                  child: Icon(
                    CupertinoIcons.person_crop_circle_fill,
                    size: 38,
                    color: widget.selected ? Colors.white : IOS27Palette.appleBlueLight,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                        color: widget.selected ? Colors.white : IOS27Palette.label(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: widget.selected ? Colors.white.withValues(alpha: 0.82) : IOS27Palette.secondaryLabel(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: widget.selected ? Colors.white.withValues(alpha: 0.85) : IOS27Palette.tertiaryLabel(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

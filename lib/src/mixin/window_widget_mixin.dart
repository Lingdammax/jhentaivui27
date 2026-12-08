import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

import '../config/ui_config.dart';
import '../service/windows_service.dart';
import '../widget/ios27/ios27_palette.dart';

mixin WindowWidgetMixin<T extends StatefulWidget> on State<T>, WindowListener {
  final FocusNode focusNode = FocusNode();

  Brightness? get titleBarBrightness => null;

  Color? get titleBarColor => null;

  double? get fullScreenTopPadding => null;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    super.dispose();
    windowManager.removeListener(this);
  }

  @override
  void onWindowMaximize() {
    setState(() {
      if (windowService.windowManagerInited) {
        windowService.saveMaximizeWindow(true);
      }
    });
  }

  @override
  void onWindowUnmaximize() {
    setState(() {
      if (windowService.windowManagerInited) {
        windowService.saveMaximizeWindow(false);
      }
    });
  }

  @override
  void onWindowResize() {
    if (GetPlatform.isLinux) {
      windowService.handleWindowResized();
    }
  }

  @override
  void onWindowResized() {
    windowService.handleWindowResized();
  }

  @override
  void onWindowEnterFullScreen() {
    setState(() {
      windowService.saveFullScreen(true);
    });
  }

  @override
  void onWindowLeaveFullScreen() {
    setState(() {
      windowService.saveFullScreen(false);
    });
  }

  Widget buildWindow({required Widget child}) {
    return wrapKeyboardListener(
      child: GetPlatform.isWindows
          ? buildWindowsTitle(child)
          : GetPlatform.isLinux
              ? buildLinuxTitle(child)
              : GetPlatform.isMacOS
                  ? buildMaxOSTitle(child)
                  : child,
    );
  }

  Widget wrapKeyboardListener({required Widget child}) {
    return KeyboardListener(
      focusNode: focusNode,
      autofocus: true,
      onKeyEvent: (KeyEvent event) async {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f11) {
          await toggleFullScreen();
        }
      },
      child: child,
    );
  }

  Widget buildWindowsTitle(Widget child) {
    if (windowService.isFullScreen) {
      return child;
    }

    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final double topOverlayPadding = mediaQuery.padding.top > 0 ? mediaQuery.padding.top : 22.0;
    final Brightness effectiveBrightness = titleBarBrightness ?? Theme.of(context).brightness;
    final bool isDark = effectiveBrightness == Brightness.dark;

    return Stack(
      children: [
        MediaQuery(
          data: mediaQuery.copyWith(
            padding: mediaQuery.padding.copyWith(top: topOverlayPadding),
            viewPadding: mediaQuery.viewPadding.copyWith(top: topOverlayPadding),
          ),
          child: child,
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: UIConfig.desktopTitleBarHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanStart: (_) => windowManager.startDragging(),
                  onDoubleTap: toggleMaximize,
                  child: const SizedBox.expand(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: _buildWindowControlCapsule(isDark),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWindowControlCapsule(bool isDark) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: isDark
                ? const Color(0xFF242428).withValues(alpha: 0.48)
                : Colors.white.withValues(alpha: 0.62),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.black.withValues(alpha: 0.08),
              width: 0.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _FloatingWindowControlButton(
                  icon: CupertinoIcons.minus,
                  iconSize: 12,
                  isDark: isDark,
                  onPressed: toggleMinimize,
                ),
                _FloatingWindowControlButton(
                  icon: windowService.isMaximized
                      ? CupertinoIcons.square_on_square
                      : CupertinoIcons.square,
                  iconSize: 11,
                  isDark: isDark,
                  onPressed: windowService.isMaximized
                      ? windowManager.unmaximize
                      : windowManager.maximize,
                ),
                _FloatingWindowControlButton(
                  icon: CupertinoIcons.xmark,
                  iconSize: 12,
                  isDark: isDark,
                  isClose: true,
                  onPressed: windowManager.close,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildLinuxTitle(Widget child) {
    return Column(
      children: [
        Container(height: 8, color: titleBarColor ?? UIConfig.backGroundColor(context)),
        Expanded(child: child),
      ],
    );
  }

  Widget buildMaxOSTitle(Widget child) {
    return Column(
      children: [
        Container(height: 8, color: titleBarColor ?? UIConfig.backGroundColor(context)),
        Expanded(child: child),
      ],
    );
  }

  Future<void> toggleFullScreen() async {
    bool isFullScreen = await windowManager.isFullScreen();
    if (isFullScreen) {
      return windowManager.setFullScreen(false);
    } else {
      if (await windowManager.isMaximized()) {
        await windowManager.unmaximize();
      }
      return windowManager.setFullScreen(true);
    }
  }

  Future<void> toggleMaximize() async {
    bool isMaximized = await windowManager.isMaximized();
    if (!isMaximized) {
      windowManager.maximize();
    } else {
      windowManager.unmaximize();
    }
  }

  Future<void> toggleMinimize() async {
    bool isMinimized = await windowManager.isMinimized();
    if (isMinimized) {
      windowManager.restore();
    } else {
      windowManager.minimize();
    }
  }
}

class _FloatingWindowControlButton extends StatefulWidget {
  final IconData icon;
  final double iconSize;
  final bool isDark;
  final bool isClose;
  final VoidCallback onPressed;

  const _FloatingWindowControlButton({
    required this.icon,
    required this.iconSize,
    required this.isDark,
    this.isClose = false,
    required this.onPressed,
  });

  @override
  State<_FloatingWindowControlButton> createState() => _FloatingWindowControlButtonState();
}

class _FloatingWindowControlButtonState extends State<_FloatingWindowControlButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color hoverBg = widget.isClose
        ? (widget.isDark ? IOS27Palette.appleRedDark : IOS27Palette.appleRedLight)
        : (widget.isDark ? Colors.white.withValues(alpha: 0.14) : Colors.black.withValues(alpha: 0.08));
    final Color pressedBg = widget.isClose
        ? (widget.isDark ? IOS27Palette.appleRedDark : IOS27Palette.appleRedLight).withValues(alpha: 0.82)
        : (widget.isDark ? Colors.white.withValues(alpha: 0.22) : Colors.black.withValues(alpha: 0.14));

    final Color iconColor = (widget.isClose && (_hovered || _pressed))
        ? Colors.white
        : (widget.isDark ? Colors.white.withValues(alpha: 0.82) : Colors.black.withValues(alpha: 0.72));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onPressed();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 26,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: _pressed ? pressedBg : (_hovered ? hoverBg : Colors.transparent),
          ),
          child: Icon(widget.icon, size: widget.iconSize, color: iconColor),
        ),
      ),
    );
  }
}

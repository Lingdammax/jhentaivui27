import 'package:animate_do/animate_do.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jhentai/src/config/ui_config.dart';
import 'package:jhentai/src/widget/eh_keyboard_listener.dart';
import 'package:jhentai/src/widget/eh_mouse_button_listener.dart';

import '../utils/route_util.dart';

extension WidgetExtension on Widget {
  Widget center([Key? key]) {
    return Center(key: key, child: this);
  }

  Widget fadeIn([Key? key]) {
    return FadeIn(key: key, child: this);
  }

  Widget fadeOut([Key? key]) {
    return FadeOut(key: key, child: this, animate: true);
  }

  Widget withListTileTheme(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.copyWith(
              titleMedium: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w400,
                letterSpacing: -0.2,
                color: UIConfig.onBackGroundColor(context),
              ),
              bodyMedium: TextStyle(
                fontSize: UIConfig.settingPageListTileSubTitleTextSize,
                color: UIConfig.onBackGroundColor(context),
              ),
              bodySmall: TextStyle(
                fontSize: 12.5,
                color: isDark ? const Color(0x99EBEBF5) : const Color(0x993C3C43),
              ),
            ),
      ),
      child: this,
    );
  }

  Widget withEscOrFifthButton2BackRightRoute() {
    return EHKeyboardListener(
      keyHandlers: {LogicalKeyboardKey.escape: popRightRoute},
      child: EHMouseButtonListener(
        mouseHandlers: {kBackMouseButton: popRightRoute},
        child: this,
      ),
    );
  }

  Widget enableMouseDrag({bool withScrollBar = true}) {
    return ScrollConfiguration(
      behavior: withScrollBar ? UIConfig.scrollBehaviourWithScrollBarWithMouse : UIConfig.scrollBehaviourWithoutScrollBarWithMouse,
      child: this,
    );
  }
}

extension StateExtension on State {
  void setStateSafely(VoidCallback fn) {
    if (mounted) {
      setState(fn);
    }
  }
}

import 'package:flutter/cupertino.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:jhentai/src/mixin/scroll_to_top_logic_mixin.dart';
import 'package:jhentai/src/mixin/scroll_to_top_state_mixin.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

mixin Scroll2TopPageMixin on Widget {
  Scroll2TopLogicMixin get scroll2TopLogic;

  Scroll2TopStateMixin get scroll2TopState;

  Widget buildFloatingActionButton() {
    return GetBuilder<Scroll2TopLogicMixin>(
      id: scroll2TopLogic.scroll2TopButtonId,
      global: false,
      init: scroll2TopLogic,
      builder: (_) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: scroll2TopLogic.shouldDisplayFAB
              ? Padding(
                  key: const ValueKey('ios27Scroll2TopOrb'),
                  padding: const EdgeInsets.only(bottom: 4),
                  child: LiquidGlassIconButton(
                    size: 46,
                    icon: const Icon(CupertinoIcons.arrow_up, size: 20),
                    onPressed: scroll2TopLogic.scroll2Top,
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('ios27Scroll2TopHidden')),
        );
      },
    );
  }
}

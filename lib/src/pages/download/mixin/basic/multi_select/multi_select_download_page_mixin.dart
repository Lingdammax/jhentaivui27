import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:jhentai/src/widget/fade_slide_widget.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

import 'multi_select_download_page_logic_mixin.dart';
import 'multi_select_download_page_state_mixin.dart';

mixin MultiSelectDownloadPageMixin on StatelessWidget {
  MultiSelectDownloadPageLogicMixin get multiSelectDownloadPageLogic;

  MultiSelectDownloadPageStateMixin get multiSelectDownloadPageState;

  Widget buildBottomAppBar() {
    return GetBuilder<MultiSelectDownloadPageLogicMixin>(
      id: multiSelectDownloadPageLogic.bottomAppbarId,
      init: multiSelectDownloadPageLogic,
      global: false,
      builder: (_) => Builder(
        builder: (context) {
          final double bottomInset = MediaQuery.paddingOf(context).bottom;
          return FadeSlideWidget(
            show: multiSelectDownloadPageState.inMultiSelectMode,
            axis: Axis.vertical,
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, math.max(bottomInset, 12) + 6),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: LiquidGlassContainer(
                    height: 56,
                    borderRadius: 28,
                    blurSigma: 26,
                    refraction: 16,
                    chromatic: 1.8,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: buildBottomAppBarButtons(),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> buildBottomAppBarButtons();
}

/// Tactile iOS 27 action button used inside the floating Liquid Glass multi-select pill.
class MultiSelectGlassActionButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool isDestructive;
  final bool isClose;
  final bool isAccent;
  final String? tooltip;

  const MultiSelectGlassActionButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.isDestructive = false,
    this.isClose = false,
    this.isAccent = false,
    this.tooltip,
  });

  @override
  State<MultiSelectGlassActionButton> createState() => _MultiSelectGlassActionButtonState();
}

class _MultiSelectGlassActionButtonState extends State<MultiSelectGlassActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final Color iconColor = widget.isDestructive
        ? IOS27Palette.appleRed(context)
        : widget.isAccent
            ? accent
            : IOS27Palette.label(context);

    Widget child = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.selectionClick();
          widget.onPressed();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.86 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutCubic,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: widget.isClose
                  ? Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.85 : 0.78),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(widget.icon, size: 16, color: IOS27Palette.secondaryLabel(context)),
                    )
                  : Icon(widget.icon, size: 21, color: iconColor),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      child = Tooltip(message: widget.tooltip!, child: child);
    }

    return child;
  }
}

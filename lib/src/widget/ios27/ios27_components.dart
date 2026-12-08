import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ios27_palette.dart';

/// Apple Settings-style colored squircle icon badge (28x28 rounded rect with subtle gloss).
class IOS27IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const IOS27IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 29,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.27),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.16)!,
            color,
            Color.lerp(color, Colors.black, 0.10)!,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.24),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.58),
    );
  }
}

/// iOS 27 Inset Grouped rounded card section with automatic 0.5px inset hairline separators.
class IOS27GroupedSection extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> children;
  final EdgeInsetsGeometry margin;
  final double dividerIndent;

  const IOS27GroupedSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.dividerIndent = 16,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool isDark = IOS27Palette.isDark(context);
    final List<Widget> separated = [];
    for (int i = 0; i < children.length; i++) {
      separated.add(children[i]);
      if (i < children.length - 1) {
        separated.add(
          Divider(
            height: 0.5,
            thickness: 0.5,
            indent: dividerIndent,
            endIndent: 0,
            color: IOS27Palette.separator(context).withValues(alpha: isDark ? 0.55 : 0.35),
          ),
        );
      }
    }

    final ContinuousRectangleBorder clipShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(32),
    );
    final ContinuousRectangleBorder cardShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(32),
      side: BorderSide(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.04),
        width: 0.5,
      ),
    );

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 7),
              child: Text(
                header!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: IOS27Palette.secondaryLabel(context),
                  letterSpacing: 0.2,
                ),
              ),
            ),
          Container(
            decoration: ShapeDecoration(
              color: IOS27Palette.cardSurface(context),
              shape: cardShape,
              shadows: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.035),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: ClipPath(
              clipper: ShapeBorderClipper(shape: clipShape),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: separated,
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 6),
              child: Text(
                footer!,
                style: TextStyle(
                  fontSize: 12,
                  color: IOS27Palette.secondaryLabel(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Native-feel iOS 27 navigation / action tile inside an [IOS27GroupedSection].
class IOS27NavigationTile extends StatefulWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Widget? trailing;
  final bool showChevron;
  final bool selected;
  final Color? titleColor;
  final VoidCallback? onTap;

  const IOS27NavigationTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.trailing,
    this.showChevron = true,
    this.selected = false,
    this.titleColor,
    this.onTap,
  });

  @override
  State<IOS27NavigationTile> createState() => _IOS27NavigationTileState();
}

class _IOS27NavigationTileState extends State<IOS27NavigationTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;

    Color bgColor = Colors.transparent;
    if (widget.selected) {
      bgColor = accent;
    } else if (_pressed) {
      bgColor = isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05);
    }

    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
        onTapUp: widget.onTap != null
            ? (_) {
                setState(() => _pressed = false);
                HapticFeedback.selectionClick();
                widget.onTap?.call();
              }
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: bgColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              if (widget.leading != null) ...[
                widget.selected
                    ? IconTheme.merge(
                        data: const IconThemeData(color: Colors.white),
                        child: widget.leading!,
                      )
                    : widget.leading!,
                const SizedBox(width: 13),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w400,
                        color: widget.selected ? Colors.white : (widget.titleColor ?? IOS27Palette.label(context)),
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: widget.selected
                              ? Colors.white.withValues(alpha: 0.82)
                              : IOS27Palette.secondaryLabel(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.trailingText != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: Text(
                    widget.trailingText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      color: widget.selected
                          ? Colors.white.withValues(alpha: 0.85)
                          : IOS27Palette.secondaryLabel(context),
                    ),
                  ),
                ),
              ],
              if (widget.trailing != null) ...[
                const SizedBox(width: 8),
                widget.trailing!,
              ],
              if (widget.showChevron) ...[
                const SizedBox(width: 6),
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: widget.selected
                      ? Colors.white.withValues(alpha: 0.85)
                      : IOS27Palette.tertiaryLabel(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Native iOS 27 switch row using [CupertinoSwitch] with Apple Green active track & haptics.
class IOS27SwitchTile extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const IOS27SwitchTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 34),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 13),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w400,
                      color: IOS27Palette.label(context),
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        color: IOS27Palette.secondaryLabel(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            CupertinoSwitch(
              value: value,
              activeTrackColor: IOS27Palette.appleGreen(context),
              onChanged: onChanged == null
                  ? null
                  : (v) {
                      HapticFeedback.selectionClick();
                      onChanged!(v);
                    },
            ),
          ],
        ),
      ),
    );
  }
}

/// Native iOS 27 slider row using [CupertinoSlider].
class IOS27SliderTile extends StatelessWidget {
  final IconData leadingIcon;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  const IOS27SliderTile({
    super.key,
    required this.leadingIcon,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(leadingIcon, size: 20, color: IOS27Palette.secondaryLabel(context)),
          const SizedBox(width: 10),
          Container(
            width: 40,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
            decoration: BoxDecoration(
              color: IOS27Palette.fill(context).withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              valueText,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: IOS27Palette.label(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: CupertinoSlider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              activeColor: accent,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
        ],
      ),
    );
  }
}

/// Option descriptor for [IOS27PickerTile].
class IOS27PickerOption<T> {
  final T value;
  final String label;
  final bool enabled;

  const IOS27PickerOption({
    required this.value,
    required this.label,
    this.enabled = true,
  });
}

/// Native iOS 27 pull-down menu picker tile replacing Android Material DropdownButton.
class IOS27PickerTile<T> extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final T value;
  final List<IOS27PickerOption<T>> options;
  final ValueChanged<T> onChanged;
  final String? valueSuffix;

  const IOS27PickerTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    required this.value,
    required this.options,
    required this.onChanged,
    this.valueSuffix,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    String currentLabel = '';
    for (final IOS27PickerOption<T> option in options) {
      if (option.value == value) {
        currentLabel = option.label;
        break;
      }
    }
    if (valueSuffix != null && valueSuffix!.isNotEmpty) {
      currentLabel = '$currentLabel $valueSuffix';
    }

    return PopupMenuButton<int>(
      tooltip: '',
      elevation: 14,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: IOS27Palette.separator(context).withValues(alpha: 0.35),
          width: 0.5,
        ),
      ),
      color: IOS27Palette.elevatedSurface(context).withValues(alpha: 0.96),
      onSelected: (int index) {
        HapticFeedback.selectionClick();
        onChanged(options[index].value);
      },
      itemBuilder: (context) => [
        for (int i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            enabled: options[i].enabled,
            height: 42,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: options[i].value == value
                      ? Icon(CupertinoIcons.checkmark, size: 16, color: accent)
                      : null,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    options[i].label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: options[i].value == value ? FontWeight.w600 : FontWeight.w400,
                      color: options[i].enabled
                          ? IOS27Palette.label(context)
                          : IOS27Palette.tertiaryLabel(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 30),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 13),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                        color: IOS27Palette.label(context),
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: IOS27Palette.secondaryLabel(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  currentLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 14.5,
                    color: IOS27Palette.secondaryLabel(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                CupertinoIcons.chevron_up_chevron_down,
                size: 14,
                color: IOS27Palette.tertiaryLabel(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

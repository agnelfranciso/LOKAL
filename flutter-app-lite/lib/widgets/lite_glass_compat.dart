import 'package:flutter/cupertino.dart';

enum GlassSurfaceStyle { solid, glass }
enum GlassSheetState { half, full }
enum GlassButtonStyle { filled, prominent, clear, transparent }

class LiquidRoundedSuperellipse {
  final double borderRadius;
  const LiquidRoundedSuperellipse({this.borderRadius = 16});
}

class LiquidGlassWidgets {
  static Future<void> initialize() async {}
  static Widget wrap({required Widget child}) => child;
}

class InheritedGlassSurfaceStyle extends StatelessWidget {
  final GlassSurfaceStyle surfaceStyle;
  final Widget child;
  const InheritedGlassSurfaceStyle({
    super.key,
    required this.surfaceStyle,
    required this.child,
  });
  @override
  Widget build(BuildContext context) => child;
}

class GlassAppBar extends StatelessWidget {
  final Widget title;
  const GlassAppBar({super.key, required this.title});
  @override
  Widget build(BuildContext context) => title;
}

class GlassTab {
  final Widget icon;
  final Widget activeIcon;
  final String label;
  const GlassTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class GlassTabBar {
  static Widget bottom({
    required int selectedIndex,
    required ValueChanged<int> onTabSelected,
    required List<GlassTab> tabs,
  }) {
    return CupertinoTabBar(
      currentIndex: selectedIndex,
      onTap: onTabSelected,
      items: [
        for (final t in tabs)
          BottomNavigationBarItem(
            icon: t.icon,
            activeIcon: t.activeIcon,
            label: t.label,
          ),
      ],
    );
  }
}

class GlassScaffold extends StatelessWidget {
  final GlassAppBar appBar;
  final Widget bottomBar;
  final Widget body;
  const GlassScaffold({
    super.key,
    required this.appBar,
    required this.bottomBar,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: appBar.title),
      child: Column(
        children: [
          Expanded(child: body),
          bottomBar,
        ],
      ),
    );
  }
}

class GlassGroupedSection extends StatelessWidget {
  final GlassSurfaceStyle? surfaceStyle;
  final EdgeInsetsGeometry? margin;
  final List<Widget> children;
  const GlassGroupedSection({
    super.key,
    this.surfaceStyle,
    this.margin,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoListSection.insetGrouped(
      margin: margin ?? EdgeInsets.zero,
      children: children,
    );
  }
}

class GlassListTile extends StatelessWidget {
  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const GlassListTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class GlassSegment {
  final String label;
  const GlassSegment({required this.label});
}

class GlassSegmentedControl extends StatelessWidget {
  final List<GlassSegment> segments;
  final int selectedIndex;
  final ValueChanged<int> onSegmentSelected;

  const GlassSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onSegmentSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<int>(
        groupValue: selectedIndex,
        children: {
          for (var i = 0; i < segments.length; i++)
            i: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(
                segments[i].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
        },
        onValueChanged: (v) {
          if (v != null) onSegmentSelected(v);
        },
      ),
    );
  }
}

class GlassButton {
  GlassButton._();
  static Widget custom({
    required VoidCallback onTap,
    bool enabled = true,
    double? width,
    double? height,
    LiquidRoundedSuperellipse? shape,
    GlassButtonStyle? style,
    Color? tintColor,
    required Widget child,
  }) {
    final isProminent = style == GlassButtonStyle.prominent;
    final bg = isProminent
        ? (enabled
            ? (tintColor ?? CupertinoColors.activeBlue)
            : CupertinoColors.systemGrey)
        : (tintColor ?? CupertinoColors.systemGrey).withValues(alpha: 0.16);
    return SizedBox(
      width: width,
      height: height ?? 48,
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        color: bg,
        borderRadius: BorderRadius.circular(shape?.borderRadius ?? 14),
        onPressed: enabled ? onTap : null,
        child: child,
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback onPressed;
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.all(8),
      minimumSize: const Size(36, 36),
      onPressed: onPressed,
      child: icon,
    );
  }
}

class GlassSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const GlassSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) =>
      CupertinoSwitch(value: value, onChanged: onChanged);
}

class GlassSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  const GlassSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => CupertinoSlider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
      );
}

class GlassStepper extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double> onChanged;

  const GlassStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.step = 1,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(32, 32),
          onPressed: value - step >= min ? () => onChanged(value - step) : null,
          child: const Icon(CupertinoIcons.minus_circle, size: 22),
        ),
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(32, 32),
          onPressed: value + step <= max ? () => onChanged(value + step) : null,
          child: const Icon(CupertinoIcons.plus_circle, size: 22),
        ),
      ],
    );
  }
}

class GlassModalSheet {
  static Future<T?> show<T>({
    required BuildContext context,
    GlassSurfaceStyle? surfaceStyle,
    GlassSheetState? initialState,
    required WidgetBuilder builder,
  }) {
    final bg = CupertinoTheme.of(context).brightness == Brightness.dark
        ? const Color(0xFF161618)
        : CupertinoColors.systemBackground;
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(top: false, child: builder(ctx)),
      ),
    );
  }
}

class GlassConfirmationDialogAction {
  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;
  final bool isDestructive;
  const GlassConfirmationDialogAction({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    this.isDestructive = false,
  });
}

Future<T?> showGlassConfirmationDialog<T>({
  required BuildContext context,
  required String title,
  required String message,
  bool showCancelButton = true,
  required List<GlassConfirmationDialogAction> actions,
}) {
  return showCupertinoDialog<T>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        for (final a in actions)
          CupertinoDialogAction(
            isDefaultAction: a.isPrimary,
            isDestructiveAction: a.isDestructive,
            onPressed: () {
              Navigator.of(ctx).pop();
              a.onPressed();
            },
            child: Text(a.label),
          ),
        if (showCancelButton)
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
      ],
    ),
  );
}

class GlassToast {
  static void show(BuildContext context, {required String message}) {
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        bottom: 90,
        left: 24,
        right: 24,
        child: CupertinoPopupSurface(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 2), entry.remove);
  }
}

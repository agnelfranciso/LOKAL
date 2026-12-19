import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class LokalTheme {
  static const btnShape = LiquidRoundedSuperellipse(borderRadius: 16);
  static const cardShape = LiquidRoundedSuperellipse(borderRadius: 22);
  static const pillShape = LiquidRoundedSuperellipse(borderRadius: 999);

  // Accent palette (iOS 27 vibrant system accents)
  static const blue = Color(0xFF0A84FF);
  static const indigo = Color(0xFF5E5CE6);
  static const purple = Color(0xFFBF5AF2);
  static const pink = Color(0xFFFF375F);
  static const red = Color(0xFFFF453A);
  static const orange = Color(0xFFFF9F0A);
  static const yellow = Color(0xFFFFD60A);
  static const green = Color(0xFF30D158);
  static const mint = Color(0xFF63E6E2);
  static const teal = Color(0xFF40C8E0);

  static const avatarColors = <Color>[
    Color(0xFF0A84FF),
    Color(0xFFFF375F),
    Color(0xFF30D158),
    Color(0xFFFF9F0A),
    Color(0xFFBF5AF2),
    Color(0xFF40C8E0),
    Color(0xFF5E5CE6),
    Color(0xFFFF453A),
    Color(0xFFFFD60A),
    Color(0xFF63E6E2),
  ];

  static bool isDark(BuildContext context) =>
      CupertinoTheme.of(context).brightness == Brightness.dark;

  static Color bg(BuildContext context) =>
      isDark(context) ? const Color(0xFF000000) : const Color(0xFFF2F2F7);

  static Color card(BuildContext context) =>
      isDark(context) ? const Color(0xFF161618) : const Color(0xFFFFFFFF);

  static Color cardElevated(BuildContext context) =>
      isDark(context) ? const Color(0xFF1F1F23) : const Color(0xFFF8F8FC);

  static Color chip(BuildContext context) =>
      isDark(context) ? const Color(0xFF232326) : const Color(0xFFEEEEF2);

  static Color border(BuildContext context) =>
      isDark(context) ? const Color(0xFF262629) : const Color(0xFFE5E5EA);

  static Color primaryText(BuildContext context) =>
      isDark(context) ? CupertinoColors.white : CupertinoColors.black;

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFF98989F) : CupertinoColors.systemGrey;

  static Color tertiaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFF636366) : const Color(0xFFAEAEB2);
}

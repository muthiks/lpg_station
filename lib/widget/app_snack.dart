import 'package:flutter/material.dart';
import 'package:lpg_station/theme/theme.dart';

/// Pop-up messages in the Night Shift style:
/// green = done, red = problem, orange = warning, grey = information.
///
/// Drop-in for SnackBar: pass the colour you would have used
/// (Colors.green / Colors.red / Colors.orange ...) and it is mapped to the theme.
SnackBar appSnackBar({
  required Widget content,
  Color? backgroundColor,
  Duration duration = const Duration(seconds: 4),
  SnackBarAction? action,
  SnackBarBehavior? behavior,
}) {
  final kind = _kindOf(backgroundColor);
  final (bg, border, fg, icon) = switch (kind) {
    _Kind.success => (AppColors.successBg, AppColors.successBorder, AppColors.successText, Icons.check_circle),
    _Kind.error => (AppColors.dangerBg, AppColors.dangerBorder, AppColors.dangerText, Icons.error_outline),
    _Kind.warning => (AppColors.warnBg, AppColors.warnBorder, AppColors.warnText, Icons.warning_amber_rounded),
    _Kind.info => (AppColors.raised, AppColors.borderStrong, AppColors.text, Icons.info_outline),
  };
  final iconColor = switch (kind) {
    _Kind.success => AppColors.success,
    _Kind.error => AppColors.danger,
    _Kind.warning => AppColors.warnText,
    _Kind.info => AppColors.info,
  };
  return SnackBar(
    behavior: behavior ?? SnackBarBehavior.floating,
    backgroundColor: bg,
    elevation: 6,
    duration: duration,
    action: action,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: border),
    ),
    content: Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: DefaultTextStyle.merge(
            style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w500),
            child: IconTheme.merge(data: IconThemeData(color: fg), child: content),
          ),
        ),
      ],
    ),
  );
}

enum _Kind { success, error, warning, info }

_Kind _kindOf(Color? c) {
  if (c == null) return _Kind.info;
  final hsv = HSVColor.fromColor(c);
  if (hsv.saturation < 0.25) return _Kind.info;
  final h = hsv.hue;
  if (h < 15 || h >= 330) return _Kind.error;
  if (h < 60) return _Kind.warning;
  if (h < 170) return _Kind.success;
  return _Kind.info;
}

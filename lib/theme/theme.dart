import 'package:flutter/material.dart';

/// "Night Shift" (Option B) palette: dark, high contrast, orange for the one main action.
class AppColors {
  static const Color background = Color(0xFF0B1220);
  static const Color surface = Color(0xFF141C2E);
  static const Color raised = Color(0xFF1B2539);
  static const Color border = Color(0xFF233048);
  static const Color borderStrong = Color(0xFF2B3954);

  static const Color text = Color(0xFFE8EDF5);
  static const Color textMuted = Color(0xFF93A0B5);
  static const Color textSoft = Color(0xFFB7C2D3);

  /// Main action (Scan, Sign in, Submit). Text on it: [onAccent].
  static const Color accent = Color(0xFFFF7A3D);
  static const Color onAccent = Color(0xFF1A0D05);
  static const Color accentText = Color(0xFFFF8A50);

  static const Color info = Color(0xFF5CB4F0);
  static const Color success = Color(0xFF2FD08A);
  static const Color successBg = Color(0xFF0E2A22);
  static const Color successBorder = Color(0xFF1E5A45);
  static const Color successText = Color(0xFF8FE3BC);

  static const Color warnBg = Color(0xFF2A1A12);
  static const Color warnBorder = Color(0xFF6B3A1F);
  static const Color warnText = Color(0xFFFFB08A);
  static const Color badgeBg = Color(0xFF3A2414);

  static const Color danger = Color(0xFFFF6B6B);
  static const Color dangerBg = Color(0xFF2A1416);
  static const Color dangerBorder = Color(0xFF6B2A2E);
  static const Color dangerText = Color(0xFFFFB4B4);
  static const Color deleteButton = Color(0xFFE5484D);
  static const Color warnIcon = Color(0xFFF5B83D);

  /// Brand blue (logo) — for small accents only.
  static const Color brandBlue = Color(0xFF0071BB);
}

class AppTheme {
  // Older screens use these names; they now map onto the Night Shift palette.
  // primaryBlue used to fill headers and panels; it now maps to the raised dark surface.
  static Color primaryBlue = AppColors.raised;
  static Color primaryOrange = AppColors.accent;
  static Color successColor = AppColors.success;
  static Color highlightColor = const Color.fromRGBO(212, 172, 13, 1);
  static Color titleColor = AppColors.text;
  static Color textColor = AppColors.text;

  /// Was the blue-to-orange gradient behind every screen: now the plain dark background.
  static LinearGradient primaryGradient = const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.background, AppColors.background],
  );

  static const TextStyle screenTitle = TextStyle(
    color: AppColors.text,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static const TextStyle sectionLabel = TextStyle(
    color: AppColors.textMuted,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
  );

  static BoxDecoration card({Color? color, Color? borderColor, double radius = 18}) => BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? AppColors.border),
      );
}

ThemeData primaryTheme = ThemeData(
  // Light scheme kept for dialogs, pickers and menus (their text is dark);
  // screens themselves draw on the dark background.
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    primary: const Color(0xFFC2470D),
  ),
  scaffoldBackgroundColor: AppColors.background,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.background,
    foregroundColor: AppColors.text,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
  ),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(color: AppColors.text, fontSize: 14),
    headlineMedium: TextStyle(
      color: AppColors.text,
      fontSize: 15,
      fontWeight: FontWeight.bold,
    ),
    titleMedium: TextStyle(
      color: AppColors.text,
      fontWeight: FontWeight.bold,
      fontSize: 18,
    ),
  ),
  cardTheme: CardThemeData(
    color: AppColors.surface,
    shadowColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: AppColors.border),
    ),
  ),
  dividerColor: AppColors.border,
  progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accent),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.accent,
      foregroundColor: AppColors.onAccent,
      minimumSize: const Size(48, 48),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.raised,
    contentTextStyle: const TextStyle(color: AppColors.text, fontSize: 14),
    actionTextColor: AppColors.accentText,
    elevation: 6,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.borderStrong),
    ),
  ),
  // Dark confirm boxes: dark card, light text, grey Cancel.
  dialogTheme: DialogThemeData(
    backgroundColor: AppColors.raised,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: const BorderSide(color: AppColors.borderStrong),
    ),
    titleTextStyle: const TextStyle(color: AppColors.text, fontSize: 20, fontWeight: FontWeight.w700),
    contentTextStyle: const TextStyle(color: AppColors.textSoft, fontSize: 14, height: 1.45),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.textSoft,
      textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
    ),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    labelStyle: TextStyle(color: AppColors.textMuted),
    hintStyle: TextStyle(color: AppColors.textMuted),
  ),
  radioTheme: RadioThemeData(
    fillColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.selected) ? AppColors.accent : AppColors.textMuted,
    ),
  ),
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.selected) ? AppColors.accent : Colors.transparent,
    ),
    checkColor: const WidgetStatePropertyAll(AppColors.onAccent),
    side: const BorderSide(color: AppColors.textMuted, width: 1.5),
  ),
);


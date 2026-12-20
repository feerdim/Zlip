import 'package:material_ui/material_ui.dart';

abstract final class ZlipColors {
  static const primary = Color(0xFF1647F5);
  static const primaryContainer = Color(0xFFEBF0FF);

  static const accent = Color(0xFF00D992);
  static const accentSoft = Color(0xFFE6FBF3);

  static const canvas = Color(0xFFF5F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const hairline = Color(0xFFE2E7EF);

  static const textPrimary = Color(0xFF0F1C2E);
  static const textMuted = Color(0xFF526071);

  static const statusOk = Color(0xFF05903F);
  static const statusOkInk = Color(0xFF046C2F);
  static const statusOkSoftInk = Color(0xFF2F7D57);
  static const statusOkBg = Color(0xFFE9F9EF);

  static Color paymentProgressLabelColor(double progress) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return textMuted;
    return Color.lerp(statusOkSoftInk, statusOkInk, clamped)!;
  }

  static LinearGradient paymentProgressGradient(double progress) {
    final clamped = progress.clamp(0.0, 1.0);
    final endColor = Color.lerp(
      statusOkBg,
      statusOkInk,
      0.25 + 0.75 * clamped,
    )!;
    return LinearGradient(colors: [statusOkBg, endColor]);
  }

  static const statusWarn = Color(0xFFFFE302);
  static const statusWarnInk = Color(0xFF0F1C2E);
  static const statusWarnBg = Color(0xFFFFFBE0);

  static const statusError = Color(0xFFF70D1A);
  static const statusErrorBorder = Color(0xFFEC0C19);
  static const statusErrorInk = Color(0xFFB90913);
  static const statusErrorBg = Color(0xFFFFF0F1);
}

abstract final class ZlipSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  static const double headerHeight = 56;
  static const double ctaHeight = 48;
}

abstract final class ZlipRadius {
  static const double pill = 8;
  static const double cta = 12;
  static const double card = 16;
  static const double sheet = 20;
}

abstract final class ZlipTypography {
  static const tabularFeatures = [FontFeature.tabularFigures()];
  static const fontDisplay = 'Plus Jakarta Sans';
  static const fontBody = 'Inter';

  static const total = TextStyle(
    fontFamily: fontDisplay,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 34 / 28,
    letterSpacing: -0.84,
    color: ZlipColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const heading = TextStyle(
    fontFamily: fontDisplay,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 24 / 18,
    letterSpacing: -0.36,
    color: ZlipColors.textPrimary,
  );

  static const headingBold = TextStyle(
    fontFamily: fontDisplay,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 24 / 18,
    letterSpacing: -0.36,
    color: ZlipColors.textPrimary,
  );

  static const title = TextStyle(
    fontFamily: fontBody,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 22 / 16,
    letterSpacing: -0.16,
    color: ZlipColors.textPrimary,
  );

  static const body = TextStyle(
    fontFamily: fontBody,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 22 / 15,
    color: ZlipColors.textPrimary,
  );

  static const bodyMedium = TextStyle(
    fontFamily: fontBody,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 22 / 15,
    color: ZlipColors.textPrimary,
  );

  static const bodySemiBold = TextStyle(
    fontFamily: fontBody,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 22 / 15,
    color: ZlipColors.textPrimary,
  );

  static const label = TextStyle(
    fontFamily: fontBody,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    color: ZlipColors.textPrimary,
  );

  static const labelSemiBold = TextStyle(
    fontFamily: fontBody,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 20 / 14,
    color: ZlipColors.textPrimary,
  );

  static const small = TextStyle(
    fontFamily: fontBody,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
    color: ZlipColors.textMuted,
  );

  static const smallMedium = TextStyle(
    fontFamily: fontBody,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
    color: ZlipColors.textMuted,
  );

  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: tabularFeatures);
}

abstract final class ZlipTheme {
  static ThemeData light() {
    final ctaShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZlipRadius.cta),
    );
    const inputRadius = BorderRadius.all(Radius.circular(ZlipRadius.cta));

    return ThemeData(
      useMaterial3: true,
      fontFamily: ZlipTypography.fontBody,
      scaffoldBackgroundColor: ZlipColors.canvas,
      colorScheme: const ColorScheme.light(
        primary: ZlipColors.primary,
        onPrimary: ZlipColors.surface,
        primaryContainer: ZlipColors.primaryContainer,
        onPrimaryContainer: ZlipColors.primary,
        secondary: ZlipColors.accent,
        onSecondary: ZlipColors.textPrimary,
        secondaryContainer: ZlipColors.accentSoft,
        onSecondaryContainer: ZlipColors.statusOkInk,
        surface: ZlipColors.surface,
        onSurface: ZlipColors.textPrimary,
        onSurfaceVariant: ZlipColors.textMuted,
        outline: ZlipColors.hairline,
        outlineVariant: ZlipColors.hairline,
        error: ZlipColors.statusError,
        onError: ZlipColors.surface,
        errorContainer: ZlipColors.statusErrorBg,
        onErrorContainer: ZlipColors.statusErrorInk,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ZlipColors.surface,
        foregroundColor: ZlipColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: ZlipSpacing.headerHeight,
        titleTextStyle: ZlipTypography.heading,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ZlipColors.primary,
          foregroundColor: ZlipColors.surface,
          disabledBackgroundColor: ZlipColors.hairline,
          disabledForegroundColor: ZlipColors.textMuted,
          minimumSize: const Size.fromHeight(ZlipSpacing.ctaHeight),
          shape: ctaShape,
          textStyle: ZlipTypography.bodySemiBold,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ZlipColors.textPrimary,
          side: const BorderSide(color: ZlipColors.hairline),
          minimumSize: const Size.fromHeight(ZlipSpacing.ctaHeight),
          shape: ctaShape,
          textStyle: ZlipTypography.bodySemiBold,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: ZlipColors.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: ZlipSpacing.lg,
          vertical: ZlipSpacing.md,
        ),
        hintStyle: ZlipTypography.body,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: ZlipColors.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: ZlipColors.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: ZlipColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: ZlipColors.statusErrorBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: ZlipColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ZlipRadius.sheet),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: ZlipColors.hairline,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

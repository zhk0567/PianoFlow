import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'visual_world.dart';

/// Shell / chrome colors — always read [VisualWorldBridge.current].
class AppColors {
  static VisualTokens get _t => VisualWorldBridge.current;

  static Color get background => _t.background;
  static Color get surface => _t.surface;
  static Color get surfaceAlt => _t.surfaceAlt;
  static Color get paper => _t.paper;
  static Color get border => _t.border;
  static Color get borderSubtle => _t.borderSubtle;
  static Color get accent => _t.accent;
  static Color get accentHover => _t.accentHover;
  static Color get accentSoft => _t.accentSoft;
  static Color get accentWarm => _t.accentWarm;
  static Color get accentWarmSoft => _t.accentWarmSoft;
  static Color get onAccent => _t.onAccent;
  static Color get textPrimary => _t.textPrimary;
  static Color get textSecondary => _t.textSecondary;
  static Color get textMuted => _t.textMuted;
  static Color get success => _t.success;
  static Color get danger => _t.danger;
  static Color get rightHand => _t.rightHand;
  static Color get leftHand => _t.leftHand;
  static Color get pianoWhite => _t.pianoWhite;
  static Color get pianoBlack => _t.pianoBlack;
  static Color get keyWait => _t.keyWait;
  static Color get onCover => _t.onCover;
  static Color get onCoverMuted => _t.onCoverMuted;
  static Color get shadow => _t.shadow;
  static Color get formalChipBg => _t.formalChipBg;
  static Color get formalChipFg => _t.formalChipFg;
  static Color get omrChipBg => _t.omrChipBg;
  static Color get omrChipFg => _t.omrChipFg;
  static Color get omrChipBorder => _t.omrChipBorder;
  static Color get starIdle => _t.starIdle;
  static Color get starActive => _t.starActive;

  /// Theme-independent dark inks for light surfaces (album washes, paper bands).
  /// Never use [textPrimary] here — dark worlds set it light for stage chrome.
  static const inkOnLight = Color(0xFF1A1612);
  static const inkOnLightSecondary = Color(0xFF3F3832);
  static const inkOnLightMuted = Color(0xFF5A534C);

  /// Theme-independent light inks for dark surfaces (covers, stage HUD).
  static const inkOnDark = Color(0xFFF2EDE6);
  static const inkOnDarkMuted = Color(0xFFB8B0A4);

  /// Label color that stays readable on [fill] regardless of world polarity.
  static Color onFill(Color fill) =>
      fill.computeLuminance() > 0.45 ? inkOnLight : inkOnDark;
}

class AppRadii {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 22.0;
}

class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

class AppLayout {
  static const homeMaxWidth = 920.0;
  static const railWidth = 88.0;
}

class AppTheme {
  static const _cjkFallback = <String>[
    'Microsoft YaHei UI',
    'Microsoft YaHei',
    'PingFang SC',
    'Noto Sans SC',
  ];

  /// Latin brand display (e.g. PianoFlow).
  static TextStyle display({
    double fontSize = 40,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.05,
    double letterSpacing = -0.8,
  }) {
    return GoogleFonts.syne(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? AppColors.textPrimary,
      height: height,
      letterSpacing: letterSpacing,
    ).copyWith(fontFamilyFallback: _cjkFallback);
  }

  /// UI / Chinese body — Noto Sans SC keeps CJK stroke weight even.
  static TextStyle body({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.45,
  }) {
    return GoogleFonts.notoSansSc(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? AppColors.textPrimary,
      height: height,
    );
  }

  static LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          VisualWorldBridge.current.heroTop,
          VisualWorldBridge.current.heroMid,
          VisualWorldBridge.current.heroBottom,
        ],
        stops: const [0.0, 0.55, 1.0],
      );

  /// Theme for the currently selected visual world.
  static ThemeData current() {
    final t = VisualWorldBridge.current;
    final isDark = t.brightness == Brightness.dark;
    final bodyBase = GoogleFonts.notoSansScTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );
    final textTheme = bodyBase.copyWith(
      displayLarge: GoogleFonts.syne(textStyle: bodyBase.displayLarge),
      displayMedium: GoogleFonts.syne(textStyle: bodyBase.displayMedium),
      displaySmall: GoogleFonts.syne(textStyle: bodyBase.displaySmall),
      headlineLarge: GoogleFonts.syne(textStyle: bodyBase.headlineLarge),
      headlineMedium: GoogleFonts.syne(textStyle: bodyBase.headlineMedium),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: t.brightness,
      textTheme: textTheme.apply(
        bodyColor: t.textPrimary,
        displayColor: t.textPrimary,
      ),
      colorScheme: ColorScheme(
        brightness: t.brightness,
        primary: t.accent,
        onPrimary: t.onAccent,
        primaryContainer: t.accentSoft,
        onPrimaryContainer: t.accent,
        secondary: t.accentWarm,
        onSecondary: t.onAccent,
        secondaryContainer: t.accentWarmSoft,
        onSecondaryContainer: t.textPrimary,
        tertiary: t.rightHand,
        onTertiary: t.onAccent,
        error: t.danger,
        onError: t.onAccent,
        surface: t.surface,
        onSurface: t.textPrimary,
        onSurfaceVariant: t.textSecondary,
        outline: t.border,
        outlineVariant: t.borderSubtle,
        surfaceContainerHighest: t.surfaceAlt,
        surfaceContainerHigh: t.paper,
        surfaceContainer: t.surface,
      ),
    );

    final cardBg = t.useGlass ? t.surface.withValues(alpha: 0.72) : t.surface;

    return base.copyWith(
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      appBarTheme: AppBarTheme(
        backgroundColor: t.surface,
        foregroundColor: t.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.notoSansSc(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: t.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: t.cardElevation,
        shadowColor: t.shadow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: t.borderSubtle),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.textPrimary,
        contentTextStyle: GoogleFonts.notoSansSc(
          color: t.onAccent,
          fontSize: 14,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: t.textSecondary,
        textColor: t.textPrimary,
      ),
      dividerTheme: DividerThemeData(color: t.borderSubtle),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: t.accent),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return t.onAccent;
          return t.paper;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return t.accent;
          return t.border;
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceAlt,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: t.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: t.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: t.accent, width: 1.4),
        ),
        hintStyle: GoogleFonts.notoSansSc(color: t.textSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.accent,
          foregroundColor: t.onAccent,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          textStyle: GoogleFonts.notoSansSc(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.textPrimary,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: t.border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.accentSoft,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.notoSansSc(
            color: selected ? t.accent : t.textSecondary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? t.accent : t.textSecondary,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: t.surface,
        indicatorColor: t.accentSoft,
        selectedIconTheme: IconThemeData(color: t.accent),
        unselectedIconTheme: IconThemeData(color: t.textSecondary),
        selectedLabelTextStyle: GoogleFonts.notoSansSc(
          color: t.accent,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: GoogleFonts.notoSansSc(
          color: t.textSecondary,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: t.surfaceAlt,
        selectedColor: t.accentSoft,
        labelStyle: GoogleFonts.notoSansSc(color: t.textPrimary),
        side: BorderSide(color: t.border),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: t.accent,
        thumbColor: t.accent,
        inactiveTrackColor: t.border,
      ),
      dividerColor: t.border,
    );
  }

  /// Backward-compatible alias — always builds from the active world.
  static ThemeData light() => current();
}

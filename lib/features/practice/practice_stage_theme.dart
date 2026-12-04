import 'package:flutter/material.dart';

import '../../shared/models/song.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/theme/visual_world.dart';

/// Practice-page-only skin. FX off → standard. FX on → decorated.
///
/// Staff Verovio paper stays cream (`#FFFBF5`) — never themed here.
/// Left/right hand identity colors stay [AppColors.leftHand] / [rightHand].
class PracticeStageTheme {
  const PracticeStageTheme({
    required this.pageBg,
    required this.panelBg,
    required this.panelAlt,
    required this.panelBorder,
    required this.accent,
    required this.accentSoft,
    required this.waterfallTop,
    required this.waterfallMid,
    required this.waterfallNear,
    required this.waterfallHitGlow,
    required this.auroraWarm,
    required this.auroraCool,
    required this.textPrimary,
    required this.textSecondary,
  });

  final Color pageBg;
  final Color panelBg;

  /// Chips / unselected segment wells (must read vs [panelBg]).
  final Color panelAlt;
  final Color panelBorder;
  final Color accent;
  final Color accentSoft;
  final Color waterfallTop;
  final Color waterfallMid;
  final Color waterfallNear;
  final Color waterfallHitGlow;
  final Color auroraWarm;
  final Color auroraCool;
  final Color textPrimary;
  final Color textSecondary;

  /// Everyday practice chrome for the active visual world.
  static PracticeStageTheme get standard {
    final t = VisualWorldBridge.current;
    return PracticeStageTheme(
      pageBg: t.stagePageBg,
      panelBg: t.stagePanelBg,
      panelAlt: t.stagePanelAlt,
      panelBorder: t.stagePanelBorder,
      accent: t.stageAccent,
      accentSoft: t.stageAccentSoft,
      waterfallTop: t.stageWaterfallTop,
      waterfallMid: t.stageWaterfallMid,
      waterfallNear: t.stageWaterfallNear,
      waterfallHitGlow: t.stageWaterfallHitGlow,
      auroraWarm: t.stageAuroraWarm,
      auroraCool: t.stageAuroraCool,
      textPrimary: t.stageTextPrimary,
      textSecondary: t.stageTextSecondary,
    );
  }

  /// Decorative stage for the active visual world.
  static PracticeStageTheme get decorated {
    final t = VisualWorldBridge.current;
    return PracticeStageTheme(
      pageBg: t.fxPageBg,
      panelBg: t.fxPanelBg,
      panelAlt: t.fxPanelAlt,
      panelBorder: t.fxPanelBorder,
      accent: t.fxAccent,
      accentSoft: t.fxAccentSoft,
      waterfallTop: t.fxWaterfallTop,
      waterfallMid: t.fxWaterfallMid,
      waterfallNear: t.fxWaterfallNear,
      waterfallHitGlow: t.fxWaterfallHitGlow,
      auroraWarm: t.fxAuroraWarm,
      auroraCool: t.fxAuroraCool,
      textPrimary: t.fxTextPrimary,
      textSecondary: t.fxTextSecondary,
    );
  }

  static PracticeStageTheme of({required bool visualFxEnabled}) =>
      visualFxEnabled ? decorated : standard;

  /// Waterfall / key hand identity — **only** LH vs RH (never voice / staff / layer).
  ///
  /// [Hand.both] shares the right-hand color so both-hands mode stays two hues.
  static Color colorForHand(Hand hand) =>
      hand == Hand.left ? AppColors.leftHand : AppColors.rightHand;

  /// Wait-target emphasis without introducing a third identity hue.
  static Color waitingFillForHand(Hand hand) =>
      Color.lerp(colorForHand(hand), Colors.white, 0.28)!;

  /// Push stage colors into Material 3 slots SegmentedButton / chips actually use.
  ThemeData applyTo(ThemeData base) {
    final scheme = base.colorScheme.copyWith(
      primary: accent,
      onPrimary: AppColors.onFill(accent),
      primaryContainer: accentSoft,
      onPrimaryContainer: accent,
      secondary: auroraCool,
      onSecondary: AppColors.onFill(auroraCool),
      secondaryContainer: accentSoft,
      onSecondaryContainer: accent,
      surface: panelBg,
      onSurface: textPrimary,
      surfaceContainerHighest: panelAlt,
      outline: panelBorder,
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: pageBg,
      iconTheme: IconThemeData(color: textPrimary),
      textTheme: base.textTheme.apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: accent,
        thumbColor: accent,
        overlayColor: accentSoft,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return accentSoft;
            return panelAlt;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return accent;
            return textSecondary;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return BorderSide(color: accent.withValues(alpha: 0.55));
            }
            return BorderSide(color: panelBorder.withValues(alpha: 0.85));
          }),
        ),
      ),
    );
  }
}

/// Hard budget for「视觉特效」— glamorous *display* only.
///
/// Isolation rules (do not violate):
/// - Never write practice clock / wait / grade logic.
/// - Never resize or transform the Verovio staff WebView for FX.
/// - [enabled]==false → no AnimationController ticking.
/// - No [ImageFilter.blur], no 3D engine.
/// - Scheme B+光效：余烬上浮 + 光柱/bloom/横扫/光锥；无水墨、无涟漪。
/// - No always-on ambient AnimationController (that was a 60 Hz paint tax).
abstract final class PracticeFxBudget {
  /// Burst length — mist needs a beat longer than a hard flash.
  static const burstMs = 1200;

  /// Fixed ambient wash strength (no ticking controller).
  static const ambientT = 0.28;

  /// Live hit bursts. A chord needs one per sounding pitch; oldest drops first.
  static const maxLiveBursts = 24;
}

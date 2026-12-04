import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../shared/models/song.dart';
import '../keyboard_geometry.dart';
import '../practice_clock.dart';
import '../practice_fx_budget.dart';
import '../practice_fx_onsets.dart';
import '../practice_models.dart';
import '../practice_stage_theme.dart';

/// Hit bursts + light wash when「视觉特效」is on.
///
/// Scheme **B + 光效**：余烬上浮 + 光柱/bloom/横扫光/软光锥/星屑。
/// 已去除水墨氛围与烟团；无外扩涟漪。
///
/// Performance: [PracticeFxBudget], no [ImageFilter.blur], own
/// [RepaintBoundary], idle when [enabled] is false.
class PracticeVisualFxOverlay extends StatefulWidget {
  const PracticeVisualFxOverlay({
    super.key,
    required this.enabled,
    required this.geometry,
    required this.hits,
    this.hitLineYFraction = 0.92,
    this.notes = const [],
    this.clock,
    this.autoplayVisual = false,
  });

  final bool enabled;
  final KeyboardGeometry geometry;
  final List<GhostHit> hits;
  final double hitLineYFraction;
  final List<ScoreNote> notes;
  final PracticeClock? clock;
  final bool autoplayVisual;

  @override
  State<PracticeVisualFxOverlay> createState() =>
      _PracticeVisualFxOverlayState();
}

class _LiveBurst {
  _LiveBurst({
    required this.x,
    required this.hand,
    required this.grade,
    required this.bornMs,
  });

  final double x;
  final Hand hand;
  final HitGrade grade;
  final int bornMs;
}

class _PracticeVisualFxOverlayState extends State<PracticeVisualFxOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst;
  final Stopwatch _age = Stopwatch();
  final List<_LiveBurst> _bursts = [];
  int _seenHits = 0;
  double? _lastAutoPos;
  final Set<String> _firedOnsets = {};

  @override
  void initState() {
    super.initState();
    _age.start();
    _burst = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: PracticeFxBudget.burstMs),
    )..addListener(_cullBursts);
    _seenHits = widget.hits.length;
    widget.clock?.addListener(_onClock);
  }

  void _onClock() {
    if (!mounted || !widget.enabled || !widget.autoplayVisual) return;
    final clock = widget.clock;
    if (clock == null) return;
    _pollAutoplayOnsets(clock.positionBeats);
  }

  @override
  void didUpdateWidget(covariant PracticeVisualFxOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clock != oldWidget.clock) {
      oldWidget.clock?.removeListener(_onClock);
      widget.clock?.addListener(_onClock);
    }
    if (!widget.enabled && oldWidget.enabled) {
      _stopBursts();
      _lastAutoPos = null;
      _firedOnsets.clear();
    }
    if (!widget.enabled) {
      _seenHits = widget.hits.length;
      return;
    }
    if (!oldWidget.enabled) {
      _seenHits = widget.hits.length;
      _lastAutoPos = null;
      _firedOnsets.clear();
    }
    _syncPracticeHits();
  }

  void _stopBursts() {
    _bursts.clear();
    _burst.stop();
    _burst.value = 0;
  }

  void _cullBursts() {
    final now = _age.elapsedMilliseconds;
    _bursts.removeWhere((r) => now - r.bornMs >= PracticeFxBudget.burstMs);
    if (_bursts.isEmpty && _burst.isAnimating) {
      _burst.stop();
      _burst.value = 0;
    }
  }

  void _syncPracticeHits() {
    final log = widget.hits;
    if (log.length < _seenHits) _seenHits = 0;
    for (var i = _seenHits; i < log.length; i++) {
      final g = log[i];
      if (!g.grade.showsFeedback) continue;
      _spawnBurst(
        midi: g.midi,
        grade: g.grade,
        hand: _handNear(g.midi, g.beat),
      );
    }
    _seenHits = log.length;
  }

  Hand _handNear(int midi, double beat) {
    Hand? best;
    var bestDist = double.infinity;
    for (final n in widget.notes) {
      if (n.midi != midi) continue;
      final d = (n.start - beat).abs();
      if (d < bestDist) {
        bestDist = d;
        best = n.hand;
      }
    }
    return best ?? Hand.right;
  }

  void _pollAutoplayOnsets(double pos) {
    if (widget.notes.isEmpty) return;
    final prev = _lastAutoPos;
    _lastAutoPos = pos;
    if (prev == null || pos + 0.08 < prev || pos - prev > 1.5) {
      _firedOnsets.clear();
      _flashWindow(pos - 0.08, pos);
      return;
    }
    _flashWindow(prev, pos);
  }

  void _flashWindow(double prev, double pos) {
    final crossed = soundingOnsetsCrossing(
      notes: widget.notes,
      prev: prev,
      pos: pos,
    );
    for (final n in crossed) {
      final key = '${n.midi}_${n.start.toStringAsFixed(4)}';
      if (!_firedOnsets.add(key)) continue;
      _spawnBurst(midi: n.midi, grade: HitGrade.perfect, hand: n.hand);
    }
  }

  void _spawnBurst({
    required int midi,
    required HitGrade grade,
    required Hand hand,
  }) {
    final x = widget.geometry.midiToCenterX(midi);
    if (x == null) return;
    _bursts.add(
      _LiveBurst(
        x: x,
        hand: hand,
        grade: grade,
        bornMs: _age.elapsedMilliseconds,
      ),
    );
    while (_bursts.length > PracticeFxBudget.maxLiveBursts) {
      _bursts.removeAt(0);
    }
    if (!_burst.isAnimating) {
      _burst.repeat();
    }
  }

  @override
  void dispose() {
    widget.clock?.removeListener(_onClock);
    _burst.removeListener(_cullBursts);
    _burst.dispose();
    _age.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _burst,
          builder: (context, _) {
            final now = _age.elapsedMilliseconds;
            return CustomPaint(
              painter: _FxPainter(
                nowMs: now,
                bursts: [
                  for (final r in _bursts)
                    _BurstPaint(
                      x: r.x,
                      hand: r.hand,
                      perfect: r.grade == HitGrade.perfect,
                      t: ((now - r.bornMs) / PracticeFxBudget.burstMs).clamp(
                        0.0,
                        1.0,
                      ),
                    ),
                ],
                ambientT: PracticeFxBudget.ambientT,
                hitLineYFraction: widget.hitLineYFraction,
              ),
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }
}

class _BurstPaint {
  const _BurstPaint({
    required this.x,
    required this.hand,
    required this.perfect,
    required this.t,
  });

  final double x;
  final Hand hand;
  final bool perfect;
  final double t;
}

/// B 余烬 + 纯光效色板（无水墨）。
abstract final class _LightPalette {
  static const ember = Color(0xFFE8A050);
  static const emberHot = Color(0xFFFFF0D0);
  static const flare = Color(0xFFFFF8EE);
  static const coolGlow = Color(0xFFB8D4FF);
}

class _FxPainter extends CustomPainter {
  _FxPainter({
    required this.nowMs,
    required this.bursts,
    required this.ambientT,
    required this.hitLineYFraction,
  });

  final int nowMs;
  final List<_BurstPaint> bursts;
  final double ambientT;
  final double hitLineYFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final hitY = size.height * hitLineYFraction;
    final stage = PracticeStageTheme.decorated;

    // 轻 aurora（弱化，不抢谱）。
    final wash = 0.04 + 0.03 * ambientT;
    canvas.drawRect(
      Rect.fromLTRB(0, hitY - 70, size.width, size.height),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            stage.accent.withValues(alpha: 0.06 + 0.03 * ambientT),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTRB(0, hitY - 70, size.width, size.height)),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, 0, size.width, size.height * 0.35),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            stage.auroraWarm.withValues(alpha: wash),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.35)),
    );

    // 命中线：细柔两层。
    canvas.drawLine(
      Offset(0, hitY),
      Offset(size.width, hitY),
      Paint()
        ..color = stage.accent.withValues(alpha: 0.05 + 0.02 * ambientT)
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(0, hitY),
      Offset(size.width, hitY),
      Paint()
        ..color = stage.accent.withValues(alpha: 0.22 + 0.08 * ambientT)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    for (final burst in bursts) {
      _paintBurstLight(canvas, size, hitY, burst);
    }
  }

  void _paintBurstLight(
    Canvas canvas,
    Size size,
    double hitY,
    _BurstPaint burst,
  ) {
    final rise = Curves.easeOutCubic.transform(burst.t);
    final life = (1.0 - Curves.easeIn.transform(burst.t)).clamp(0.0, 1.0);
    final handColor = PracticeStageTheme.colorForHand(burst.hand);
    final perfect = burst.perfect;
    final origin = Offset(burst.x, hitY);
    final flash = (1.0 - Curves.easeOut.transform((burst.t * 2.4).clamp(0.0, 1.0)))
        .clamp(0.0, 1.0);

    // 矮细光柱（弱化）。
    final pillarH = size.height * (perfect ? 0.18 : 0.13);
    final pillarRect = Rect.fromCenter(
      center: Offset(burst.x, hitY - pillarH * 0.45),
      width: perfect ? 12.0 : 9.0,
      height: pillarH,
    );
    canvas.drawRect(
      pillarRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            handColor.withValues(alpha: 0.16 * life),
            _LightPalette.ember.withValues(alpha: 0.07 * life),
            Colors.transparent,
          ],
        ).createShader(pillarRect),
    );
    final core = Rect.fromCenter(
      center: Offset(burst.x, hitY - pillarH * 0.4),
      width: 2.5,
      height: pillarH * 0.7,
    );
    canvas.drawRect(
      core,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            _LightPalette.flare.withValues(alpha: 0.28 * life),
            Colors.transparent,
          ],
        ).createShader(core),
    );

    // 击点 bloom（小、淡）。
    canvas.drawCircle(
      origin,
      (perfect ? 18.0 : 14.0) * life,
      Paint()..color = handColor.withValues(alpha: 0.08 * life),
    );
    canvas.drawCircle(
      origin,
      (perfect ? 7.0 : 5.5) * life,
      Paint()..color = _LightPalette.ember.withValues(alpha: 0.14 * life),
    );
    canvas.drawCircle(
      origin,
      (perfect ? 3.0 : 2.5) * (0.6 + 0.4 * life),
      Paint()..color = _LightPalette.flare.withValues(alpha: 0.35 * life),
    );

    // 轻横扫（短促、窄）。
    final sweepW = (perfect ? 48.0 : 36.0) * flash * life;
    if (sweepW > 4) {
      canvas.drawLine(
        Offset(burst.x - sweepW, hitY),
        Offset(burst.x + sweepW, hitY),
        Paint()
          ..color = _LightPalette.flare.withValues(alpha: 0.18 * flash * life)
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // —— B 余烬上浮（少而淡）——
    final emberCount = perfect ? 7 : 5;
    for (var i = 0; i < emberCount; i++) {
      final seed = burst.x * 0.029 + i * 2.718;
      final phase = _fract(seed * 1.3);
      final sway = math.sin(burst.t * (3.2 + phase * 1.4) + seed) *
          (2.5 + i * 0.55) *
          (0.2 + rise * 0.75);
      final travel = rise * (32 + i * 8 + phase * 24);
      final wx = burst.x + (i / emberCount - 0.5) * 6 + sway;
      final wy = hitY - travel - phase * 4;
      final eLife =
          life * (1.0 - i / (emberCount + 1.5)) * (0.5 + 0.5 * phase);
      if (eLife < 0.04) continue;

      final r = 1.2 + phase * 1.6;
      canvas.drawCircle(
        Offset(wx, wy),
        r * 2.0,
        Paint()..color = _LightPalette.ember.withValues(alpha: 0.08 * eLife),
      );
      canvas.drawCircle(
        Offset(wx, wy),
        r,
        Paint()..color = _LightPalette.emberHot.withValues(alpha: 0.28 * eLife),
      );
      final streak = 5 + phase * 8;
      canvas.drawLine(
        Offset(wx, wy + streak * 0.25),
        Offset(wx + sway * 0.1, wy - streak * 0.65),
        Paint()
          ..color = _LightPalette.ember.withValues(alpha: 0.18 * eLife)
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // 少量星屑。
    final sparkCount = perfect ? 5 : 3;
    for (var i = 0; i < sparkCount; i++) {
      final seed = burst.x * 0.041 + i * 3.14;
      final phase = _fract(seed);
      final ang = seed * 1.7;
      final rad = rise * (12 + phase * 22);
      final sx = burst.x + math.cos(ang) * rad * 0.3;
      final sy = hitY - rise * (18 + i * 6 + phase * 14);
      final sLife = life * (0.85 - phase * 0.35) * (1.0 - burst.t * 0.5);
      if (sLife < 0.05) continue;
      canvas.drawCircle(
        Offset(sx, sy),
        0.9 + phase,
        Paint()..color = _LightPalette.flare.withValues(alpha: 0.28 * sLife),
      );
    }
  }

  static double _fract(double v) {
    final f = v - v.floorToDouble();
    return f < 0 ? f + 1 : f;
  }

  @override
  bool shouldRepaint(covariant _FxPainter old) {
    if (old.nowMs != nowMs ||
        old.ambientT != ambientT ||
        old.hitLineYFraction != hitLineYFraction ||
        old.bursts.length != bursts.length) {
      return true;
    }
    for (var i = 0; i < bursts.length; i++) {
      final a = old.bursts[i];
      final b = bursts[i];
      if (a.x != b.x ||
          a.hand != b.hand ||
          a.perfect != b.perfect ||
          a.t != b.t) {
        return true;
      }
    }
    return false;
  }
}

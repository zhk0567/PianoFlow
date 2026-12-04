import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../shared/models/song.dart';
import 'album_cover_catalog.dart';

/// Catalog cover: local scenic photo when mapped, else deterministic vinyl-like art.
/// Photos are Unsplash License stock (see assets/covers/ATTRIBUTION.md) — not official art.
class AlbumCoverArt extends StatelessWidget {
  const AlbumCoverArt({
    super.key,
    required this.song,
    this.borderRadius = BorderRadius.zero,
  });

  final SongSummary song;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final asset = AlbumCoverCatalog.assetFor(song);
    return ClipRRect(
      borderRadius: borderRadius,
      child: asset != null
          ? Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (context, error, stack) => CustomPaint(
                    painter: _AlbumCoverPainter(song: song),
                    child: const SizedBox.expand(),
                  ),
                ),
                const CustomPaint(
                  painter: _CoverReadabilityScrim(),
                  child: SizedBox.expand(),
                ),
              ],
            )
          : CustomPaint(
              painter: _AlbumCoverPainter(song: song),
              child: const SizedBox.expand(),
            ),
    );
  }
}

/// Bottom + vignette scrim so white title text stays readable on bright photos.
class _CoverReadabilityScrim extends CustomPainter {
  const _CoverReadabilityScrim();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Light overall dim — keeps scenic feel while taming sheet/cloud highlights.
    canvas.drawRect(
      rect,
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    final vig = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.5, size.height * 0.36),
        size.shortestSide * 0.92,
        [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.52),
        ],
        const [0.32, 1.0],
      );
    canvas.drawRect(rect, vig);

    // Taller, denser bottom band under title / subtitle.
    final scrim = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, size.height * 0.32),
        Offset(0, size.height),
        [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.55),
          Colors.black.withValues(alpha: 0.82),
          Colors.black.withValues(alpha: 0.94),
        ],
        const [0.0, 0.42, 0.72, 1.0],
      );
    canvas.drawRect(rect, scrim);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _CoverTheme {
  stars,
  moon,
  wind,
  floral,
  classical,
  warmSpark,
  keys,
  ocean,
  ember,
}

class _AlbumCoverPainter extends CustomPainter {
  _AlbumCoverPainter({required this.song});

  final SongSummary song;

  int get _seed => song.id.hashCode.abs();

  _CoverTheme get _theme {
    final t = '${song.title} ${song.genre} ${song.artist}'.toLowerCase();
    if (RegExp(r'星|star|twinkle|银河|夜空').hasMatch(t)) return _CoverTheme.stars;
    if (RegExp(r'夜|nocturne|moon|月光|clair').hasMatch(t)) {
      return _CoverTheme.moon;
    }
    if (RegExp(r'风|wind|blowin|breeze').hasMatch(t)) return _CoverTheme.wind;
    if (RegExp(r'花|ciao|bella|玫瑰|poppy|春|菊').hasMatch(t)) {
      return _CoverTheme.floral;
    }
    if (RegExp(r'canon|卡农|pachelbel|巴赫|bach|奏鸣|sonata|莫扎特|贝多芬|肖邦')
        .hasMatch(t)) {
      return _CoverTheme.classical;
    }
    if (RegExp(r'圣诞|christmas|merry|铃').hasMatch(t)) {
      return _CoverTheme.warmSpark;
    }
    if (RegExp(r'琴|piano|练习|练习曲|etude').hasMatch(t)) return _CoverTheme.keys;
    if (RegExp(r'海|river|水|雨|波').hasMatch(t)) return _CoverTheme.ocean;
    final themes = _CoverTheme.values;
    return themes[_seed % themes.length];
  }

  (Color, Color, Color) get _palette {
    switch (_theme) {
      case _CoverTheme.stars:
        return (
          const Color(0xFF070B18),
          const Color(0xFF152044),
          const Color(0xFF3A4A8A),
        );
      case _CoverTheme.moon:
        return (
          const Color(0xFF0A0E18),
          const Color(0xFF1A2438),
          const Color(0xFF6A7A98),
        );
      case _CoverTheme.wind:
        return (
          const Color(0xFF101820),
          const Color(0xFF2A3A40),
          const Color(0xFF8AA0A8),
        );
      case _CoverTheme.floral:
        return (
          const Color(0xFF180810),
          const Color(0xFF3A1020),
          const Color(0xFFA03848),
        );
      case _CoverTheme.classical:
        return (
          const Color(0xFF120E0A),
          const Color(0xFF2A2218),
          const Color(0xFF8A6A40),
        );
      case _CoverTheme.warmSpark:
        return (
          const Color(0xFF140C08),
          const Color(0xFF3A2410),
          const Color(0xFFC08030),
        );
      case _CoverTheme.keys:
        return (
          const Color(0xFF0A0A0E),
          const Color(0xFF1C1C24),
          const Color(0xFF4A5568),
        );
      case _CoverTheme.ocean:
        return (
          const Color(0xFF061018),
          const Color(0xFF0E2838),
          const Color(0xFF2A6888),
        );
      case _CoverTheme.ember:
        return (
          const Color(0xFF100808),
          const Color(0xFF301410),
          const Color(0xFFA05028),
        );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(_seed);
    final pal = _palette;
    final rect = Offset.zero & size;

    final bg = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, 0),
        Offset(size.width * 0.15, size.height),
        [pal.$1, pal.$2, Color.lerp(pal.$2, pal.$3, 0.5)!],
        const [0.0, 0.5, 1.0],
      );
    canvas.drawRect(rect, bg);

    // Soft vinyl groove rings — reads as album sleeve, not random noise.
    final hub = Offset(size.width * 0.52, size.height * 0.36);
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.white.withValues(alpha: 0.045);
    for (var i = 3; i < 14; i++) {
      canvas.drawCircle(hub, size.shortestSide * (0.08 + i * 0.035), groove);
    }
    canvas.drawCircle(
      hub,
      size.shortestSide * 0.055,
      Paint()..color = pal.$3.withValues(alpha: 0.35),
    );

    final wash = Paint()
      ..shader = ui.Gradient.linear(
        Offset(size.width, 0),
        Offset(0, size.height * 0.65),
        [
          pal.$3.withValues(alpha: 0.28),
          Colors.transparent,
        ],
      );
    canvas.drawRect(rect, wash);

    switch (_theme) {
      case _CoverTheme.stars:
        _paintStars(canvas, size, rng, pal.$3);
      case _CoverTheme.moon:
        _paintMoon(canvas, size, rng, pal.$3);
      case _CoverTheme.wind:
        _paintWind(canvas, size, rng, pal.$3);
      case _CoverTheme.floral:
        _paintFloral(canvas, size, rng, pal.$3);
      case _CoverTheme.classical:
        _paintClassical(canvas, size, rng, pal.$3);
      case _CoverTheme.warmSpark:
        _paintWarmSpark(canvas, size, rng, pal.$3);
      case _CoverTheme.keys:
        _paintKeys(canvas, size, rng, pal.$3);
      case _CoverTheme.ocean:
        _paintOcean(canvas, size, rng, pal.$3);
      case _CoverTheme.ember:
        _paintEmber(canvas, size, rng, pal.$3);
    }

    // Sparse film grain only (was 90 noisy dots).
    final grain = Paint()..color = Colors.white.withValues(alpha: 0.028);
    for (var i = 0; i < 22; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        0.6 + rng.nextDouble() * 0.9,
        grain,
      );
    }

    final vig = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.5, size.height * 0.4),
        size.shortestSide * 0.88,
        [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.62),
        ],
        const [0.38, 1.0],
      );
    canvas.drawRect(rect, vig);

    final scrim = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, size.height * 0.34),
        Offset(0, size.height),
        [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.58),
          Colors.black.withValues(alpha: 0.84),
          Colors.black.withValues(alpha: 0.94),
        ],
        const [0.0, 0.42, 0.72, 1.0],
      );
    canvas.drawRect(rect, scrim);
  }

  void _paintStars(Canvas canvas, Size size, math.Random rng, Color accent) {
    for (var i = 0; i < 36; i++) {
      final p = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height * 0.7,
      );
      final r = 0.7 + rng.nextDouble() * 1.6;
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.4 + rng.nextDouble() * 0.45),
      );
      if (i % 8 == 0) {
        canvas.drawCircle(
          p,
          r * 3.5,
          Paint()..color = accent.withValues(alpha: 0.14),
        );
      }
    }
    final band = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, size.height * 0.25),
        Offset(size.width, size.height * 0.55),
        [
          Colors.transparent,
          accent.withValues(alpha: 0.16),
          Colors.transparent,
        ],
      );
    canvas.drawRect(Offset.zero & size, band);
  }

  void _paintMoon(Canvas canvas, Size size, math.Random rng, Color accent) {
    final c = Offset(size.width * 0.72, size.height * 0.28);
    canvas.drawCircle(
      c,
      size.shortestSide * 0.22,
      Paint()..color = const Color(0xFFE8E4D8).withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      c.translate(-size.shortestSide * 0.06, -size.shortestSide * 0.02),
      size.shortestSide * 0.18,
      Paint()..color = const Color(0xFF0A0E18).withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      c,
      size.shortestSide * 0.38,
      Paint()..color = accent.withValues(alpha: 0.12),
    );
    for (var i = 0; i < 12; i++) {
      canvas.drawCircle(
        Offset(
          rng.nextDouble() * size.width,
          rng.nextDouble() * size.height * 0.5,
        ),
        0.8 + rng.nextDouble(),
        Paint()..color = Colors.white.withValues(alpha: 0.4),
      );
    }
  }

  void _paintWind(Canvas canvas, Size size, math.Random rng, Color accent) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = accent.withValues(alpha: 0.38);
    for (var i = 0; i < 9; i++) {
      final y = size.height * (0.16 + i * 0.065);
      final path = Path()
        ..moveTo(-10, y)
        ..cubicTo(
          size.width * 0.25,
          y + (rng.nextDouble() - 0.5) * 24,
          size.width * 0.6,
          y + (rng.nextDouble() - 0.5) * 30,
          size.width + 10,
          y + (rng.nextDouble() - 0.5) * 16,
        );
      canvas.drawPath(path, p);
    }
    final hub = Offset(size.width * 0.7, size.height * 0.38);
    final blade = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2 + 0.3;
      canvas.drawLine(
        hub,
        hub + Offset(math.cos(a), math.sin(a)) * size.shortestSide * 0.22,
        blade,
      );
    }
    canvas.drawCircle(
      hub,
      5,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  void _paintFloral(Canvas canvas, Size size, math.Random rng, Color accent) {
    final center = Offset(size.width * 0.62, size.height * 0.36);
    for (var ring = 0; ring < 3; ring++) {
      final petals = 6 + ring;
      final rad = size.shortestSide * (0.1 + ring * 0.07);
      for (var i = 0; i < petals; i++) {
        final a = i * (math.pi * 2 / petals) + ring * 0.2;
        final p = center + Offset(math.cos(a), math.sin(a)) * rad;
        canvas.drawOval(
          Rect.fromCenter(
            center: p,
            width: rad * 0.7,
            height: rad * 0.45,
          ),
          Paint()..color = accent.withValues(alpha: 0.28 - ring * 0.06),
        );
      }
    }
    canvas.drawCircle(
      center,
      size.shortestSide * 0.06,
      Paint()..color = const Color(0xFFE8C040).withValues(alpha: 0.7),
    );
  }

  void _paintClassical(
    Canvas canvas,
    Size size,
    math.Random rng,
    Color accent,
  ) {
    final oval = Rect.fromCenter(
      center: Offset(size.width * 0.55, size.height * 0.38),
      width: size.shortestSide * 0.55,
      height: size.shortestSide * 0.68,
    );
    canvas.drawOval(
      oval,
      Paint()..color = accent.withValues(alpha: 0.22),
    );
    canvas.drawOval(
      oval.deflate(8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFD4B070).withValues(alpha: 0.45),
    );
    final face = Paint()
      ..color = const Color(0xFFC8B090).withValues(alpha: 0.35);
    canvas.drawOval(
      Rect.fromCenter(
        center: oval.center.translate(0, -4),
        width: oval.width * 0.55,
        height: oval.height * 0.55,
      ),
      face,
    );
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFFD4B070).withValues(alpha: 0.3);
    canvas.drawRect(
      Rect.fromLTWH(14, 14, size.width - 28, size.height - 28),
      frame,
    );
  }

  void _paintWarmSpark(
    Canvas canvas,
    Size size,
    math.Random rng,
    Color accent,
  ) {
    for (var i = 0; i < 28; i++) {
      final p = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height * 0.65,
      );
      canvas.drawCircle(
        p,
        1.2 + rng.nextDouble() * 2.2,
        Paint()
          ..color = accent.withValues(alpha: 0.35 + rng.nextDouble() * 0.4),
      );
      if (i % 6 == 0) {
        canvas.drawCircle(p, 7, Paint()..color = accent.withValues(alpha: 0.1));
      }
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.4),
        width: size.shortestSide * 0.7,
        height: size.shortestSide * 0.5,
      ),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = accent.withValues(alpha: 0.35),
    );
  }

  void _paintKeys(Canvas canvas, Size size, math.Random rng, Color accent) {
    final keyW = size.width / 14;
    for (var i = 0; i < 14; i++) {
      final x = i * keyW;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x + 1,
            size.height * 0.22,
            keyW - 2,
            size.height * 0.42,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.08 + (i % 3) * 0.03),
      );
    }
    for (var i = 0; i < 10; i++) {
      if (i % 7 == 2 || i % 7 == 6) continue;
      final x = (i + 0.65) * keyW;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height * 0.22, keyW * 0.55, size.height * 0.25),
          const Radius.circular(1.5),
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.45),
      );
    }
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.18),
      size.shortestSide * 0.12,
      Paint()..color = accent.withValues(alpha: 0.2),
    );
  }

  void _paintOcean(Canvas canvas, Size size, math.Random rng, Color accent) {
    for (var i = 0; i < 7; i++) {
      final y = size.height * (0.35 + i * 0.07);
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 18) {
        path.lineTo(
          x,
          y + math.sin(x * 0.04 + i) * (6 + i.toDouble()),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = accent.withValues(alpha: 0.22 + i * 0.04),
      );
    }
    canvas.drawCircle(
      Offset(size.width * 0.75, size.height * 0.22),
      size.shortestSide * 0.1,
      Paint()..color = const Color(0xFFE8E0C0).withValues(alpha: 0.35),
    );
  }

  void _paintEmber(Canvas canvas, Size size, math.Random rng, Color accent) {
    for (var i = 0; i < 22; i++) {
      final x = size.width * (0.2 + rng.nextDouble() * 0.6);
      final y = size.height * (0.55 - rng.nextDouble() * 0.4);
      canvas.drawCircle(
        Offset(x, y),
        1.5 + rng.nextDouble() * 2.8,
        Paint()
          ..color = accent.withValues(alpha: 0.28 + rng.nextDouble() * 0.35),
      );
    }
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.5, size.height * 0.7),
        size.shortestSide * 0.55,
        [
          accent.withValues(alpha: 0.4),
          Colors.transparent,
        ],
      );
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant _AlbumCoverPainter oldDelegate) =>
      oldDelegate.song.id != song.id ||
      oldDelegate.song.scoreKind != song.scoreKind;
}

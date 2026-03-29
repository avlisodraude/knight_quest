import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'dart:math';

enum ObstacleType { boulder, magicTrap, firePit, lightning }

class Obstacle {
  double x;
  double y;
  final ObstacleType type;
  double animPhase = 0;
  bool isDestroyed = false;

  // Sprite sheet — 4 frames in a row, one per obstacle type
  static ui.Image? _spriteSheet;
  static bool _loadingSprite = false;
  static const double _spriteFrameW = 200.0;
  static const double _spriteFrameH = 200.0;

  static Future<void> loadSprites() async {
    if (_spriteSheet != null || _loadingSprite) return;
    _loadingSprite = true;
    try {
      final data = await rootBundle.load('assets/images/obstacles.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _spriteSheet = frame.image;
    } catch (e) {
      _spriteSheet = null;
    }
    _loadingSprite = false;
  }

  static const double boulderSize = 52.0;
  static const double trapWidth = 56.0;
  static const double trapHeight = 40.0;
  static const double firePitWidth = 64.0;
  static const double firePitHeight = 48.0;
  static const double lightningWidth = 36.0;
  static const double lightningHeight = 80.0;

  final Random _random = Random();
  late List<_Flame> _flames;
  late List<_LightningBolt> _bolts;
  double _boulderRotation = 0;

  Obstacle({
    required this.x,
    required this.y,
    required this.type,
  }) {
    _flames = List.generate(type == ObstacleType.firePit ? 6 : 3, (i) {
      return _Flame(
        offsetX: (i - 2.5) * 9.0,
        phase: i * 1.1,
        height: 18 + _random.nextDouble() * 16,
        width: 8 + _random.nextDouble() * 6,
      );
    });
    _bolts = List.generate(3, (i) => _LightningBolt(seed: i * 7));
  }

  double get width {
    switch (type) {
      case ObstacleType.boulder: return boulderSize;
      case ObstacleType.magicTrap: return trapWidth;
      case ObstacleType.firePit: return firePitWidth;
      case ObstacleType.lightning: return lightningWidth;
    }
  }

  double get height {
    switch (type) {
      case ObstacleType.boulder: return boulderSize;
      case ObstacleType.magicTrap: return trapHeight;
      case ObstacleType.firePit: return firePitHeight;
      case ObstacleType.lightning: return lightningHeight;
    }
  }

  void update(double dt, double speed) {
    x -= speed * dt;
    animPhase += dt * 4.0;
    if (animPhase > pi * 2) animPhase -= pi * 2;
    if (type == ObstacleType.boulder) {
      _boulderRotation += dt * (speed / 60.0);
    }
  }

  Rect get hitbox {
    switch (type) {
      case ObstacleType.boulder:
        return Rect.fromLTWH(x + 6, y - boulderSize + 6, boulderSize - 12, boulderSize - 8);
      case ObstacleType.magicTrap:
        return Rect.fromLTWH(x + 8, y - trapHeight + 4, trapWidth - 16, trapHeight - 4);
      case ObstacleType.firePit:
        return Rect.fromLTWH(x + 6, y - firePitHeight + 8, firePitWidth - 12, firePitHeight - 8);
      case ObstacleType.lightning:
        return Rect.fromLTWH(x + 8, y - lightningHeight + 4, lightningWidth - 16, lightningHeight);
    }
  }

  void paint(Canvas canvas) {
    if (_spriteSheet != null) {
      _paintSprite(canvas);
    } else {
      switch (type) {
        case ObstacleType.boulder:   _paintBoulder(canvas); break;
        case ObstacleType.magicTrap: _paintMagicTrap(canvas); break;
        case ObstacleType.firePit:   _paintFirePit(canvas); break;
        case ObstacleType.lightning: _paintLightning(canvas); break;
      }
    }
    // Always draw animated glow on top of sprite
    _paintGlow(canvas);
  }

  void _paintSprite(Canvas canvas) {
    // Sprite sheet: 4 frames in a row, one per obstacle type
    final col = type.index.clamp(0, 3);
    final src = Rect.fromLTWH(col * _spriteFrameW, 0, _spriteFrameW, _spriteFrameH);

    // Draw slightly larger than hitbox for visual appeal
    const pad = 8.0;
    final dst = Rect.fromLTWH(
      x - pad,
      y - height - pad,
      width + pad * 2,
      height + pad * 2,
    );

    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.drawImageRect(_spriteSheet!, src, dst, paint);
  }

  void _paintGlow(Canvas canvas) {
    // Animated glow overlay on top of sprite for all obstacle types
    final pulse = (sin(animPhase) + 1) / 2;
    final paint = Paint();
    final cx = x + width / 2;
    final cy = y - height / 2;

    Color glowColor;
    switch (type) {
      case ObstacleType.boulder:
        glowColor = const Color(0xFFFF8800).withOpacity(0.15 + pulse * 0.1);
        break;
      case ObstacleType.magicTrap:
        glowColor = const Color(0xFFAA00FF).withOpacity(0.2 + pulse * 0.15);
        break;
      case ObstacleType.firePit:
        glowColor = const Color(0xFFFF4400).withOpacity(0.2 + pulse * 0.15);
        break;
      case ObstacleType.lightning:
        glowColor = const Color(0xFFFFFF00).withOpacity(0.15 + pulse * 0.2);
        break;
    }

    paint.color = glowColor;
    paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(Offset(cx, cy), width * 0.6, paint);
    paint.maskFilter = null;
  }

  // ─── BOULDER ────────────────────────────────────────────────────────────────
  void _paintBoulder(Canvas canvas) {
    final cx = x + boulderSize / 2;
    final cy = y - boulderSize / 2;
    const r = boulderSize / 2;
    final paint = Paint();

    // Outer glow
    for (int i = 3; i >= 1; i--) {
      paint.color = const Color(0xFFFFAA44).withOpacity(0.08 * i);
      canvas.drawCircle(Offset(cx, cy), r + i * 5, paint);
    }

    // Shadow
    paint.color = Colors.black.withOpacity(0.3);
    canvas.drawOval(Rect.fromLTWH(x + 4, y - 10, boulderSize - 8, 12), paint);

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(_boulderRotation);
    canvas.translate(-cx, -cy);

    paint.color = const Color(0xFF999999);
    canvas.drawCircle(Offset(cx, cy), r, paint);
    paint.color = const Color(0xFFBBBBBB);
    canvas.drawCircle(Offset(cx - r * 0.25, cy - r * 0.25), r * 0.65, paint);
    paint.color = const Color(0xFFCCCCCC);
    canvas.drawCircle(Offset(cx - r * 0.3, cy - r * 0.3), r * 0.3, paint);

    paint.color = const Color(0xFF444444);
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 1.5;
    final crack1 = Path()
      ..moveTo(cx - 4, cy - 8)
      ..lineTo(cx + 2, cy + 2)
      ..lineTo(cx + 8, cy + 6);
    canvas.drawPath(crack1, paint);
    final crack2 = Path()
      ..moveTo(cx - 10, cy + 2)
      ..lineTo(cx - 4, cy + 8);
    canvas.drawPath(crack2, paint);
    paint.style = PaintingStyle.fill;

    paint.color = const Color(0xFF4A7C3F).withOpacity(0.7);
    canvas.drawCircle(Offset(cx + 6, cy - 10), 5, paint);
    canvas.drawCircle(Offset(cx - 8, cy + 6), 4, paint);

    canvas.restore();

    paint.color = Colors.white.withOpacity(0.35);
    canvas.drawCircle(Offset(cx - r * 0.28, cy - r * 0.28), r * 0.18, paint);
  }

  // ─── MAGIC TRAP ─────────────────────────────────────────────────────────────
  void _paintMagicTrap(Canvas canvas) {
    final pulse = (sin(animPhase) + 1) / 2;
    final paint = Paint();
    final centerX = x + trapWidth / 2;

    for (int i = 3; i >= 1; i--) {
      paint.color = const Color(0xFFBB00FF).withOpacity((0.06 + pulse * 0.08) * i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - i * 6, y - trapHeight - i * 6,
              trapWidth + i * 12, trapHeight + i * 12),
          Radius.circular(12 + i * 2),
        ),
        paint,
      );
    }

    paint.color = const Color(0xFF1A0035);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y - 18, trapWidth, 18),
        const Radius.circular(6),
      ),
      paint,
    );

    paint.color = const Color(0xFFCC44FF).withOpacity(0.6 + pulse * 0.4);
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 1.5;
    canvas.drawRect(Rect.fromLTWH(x + 6, y - 15, 10, 10), paint);
    canvas.drawRect(Rect.fromLTWH(x + trapWidth - 16, y - 15, 10, 10), paint);
    paint.style = PaintingStyle.fill;

    for (int i = 0; i < 4; i++) {
      final spikeX = x + 6.0 + i * 13.0;
      final spikePhase = animPhase + i * 0.8;
      final spikeH = 18.0 + sin(spikePhase) * 7 + (i % 2) * 5;
      final spikeW = 8.0 + sin(spikePhase * 1.3) * 2;

      final grad1 = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFFFF00FF).withOpacity(0.9),
          const Color(0xFFBB00FF).withOpacity(0.5),
          Colors.transparent,
        ],
      );
      paint.shader = grad1.createShader(
          Rect.fromLTWH(spikeX, y - 18 - spikeH, spikeW, spikeH));
      canvas.drawPath(_buildFlamePath(spikeX, y - 18, spikeW, spikeH, spikePhase), paint);
      paint.shader = null;

      paint.color = const Color(0xFFFFFFFF).withOpacity(0.4 + pulse * 0.3);
      canvas.drawPath(_buildFlamePath(
          spikeX + spikeW * 0.25, y - 18, spikeW * 0.5, spikeH * 0.6, spikePhase), paint);
    }

    paint.color = Colors.white.withOpacity(0.5 + pulse * 0.5);
    final sparkPositions = [
      Offset(x + 4, y - trapHeight - 4 - pulse * 6),
      Offset(centerX, y - trapHeight - 8 - pulse * 4),
      Offset(x + trapWidth - 4, y - trapHeight - 4 - pulse * 5),
    ];
    for (final sp in sparkPositions) {
      canvas.drawCircle(sp, 2.5, paint);
    }
  }

  // ─── FIRE PIT ───────────────────────────────────────────────────────────────
  void _paintFirePit(Canvas canvas) {
    final paint = Paint();
    final centerX = x + firePitWidth / 2;

    for (int i = 3; i >= 1; i--) {
      paint.color = const Color(0xFFFF4400).withOpacity(0.07 * i);
      canvas.drawOval(
        Rect.fromLTWH(x - i * 5, y - firePitHeight * 0.4 - i * 4,
            firePitWidth + i * 10, firePitHeight * 0.6 + i * 8),
        paint,
      );
    }

    paint.color = const Color(0xFF2A1A00);
    canvas.drawOval(Rect.fromLTWH(x, y - 14, firePitWidth, 14), paint);
    paint.color = const Color(0xFF3D2800);
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 3;
    canvas.drawOval(Rect.fromLTWH(x, y - 14, firePitWidth, 14), paint);
    paint.style = PaintingStyle.fill;

    final lavaGlow = (sin(animPhase * 0.7) + 1) / 2;
    paint.color = const Color(0xFFFF6600).withOpacity(0.6 + lavaGlow * 0.3);
    canvas.drawOval(Rect.fromLTWH(x + 6, y - 11, firePitWidth - 12, 8), paint);

    for (final flame in _flames) {
      final fPhase = animPhase + flame.phase;
      final fH = flame.height + sin(fPhase) * 6;
      final fW = flame.width + sin(fPhase * 1.4) * 2;
      final fX = centerX + flame.offsetX - fW / 2;
      final fY = y - 14;

      final grad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFFFF2200),
          const Color(0xFFFF8800),
          const Color(0xFFFFDD00).withOpacity(0.6),
          Colors.transparent,
        ],
        stops: const [0.0, 0.4, 0.75, 1.0],
      );
      paint.shader = grad.createShader(Rect.fromLTWH(fX, fY - fH, fW, fH));
      canvas.drawPath(_buildFlamePath(fX, fY, fW, fH, fPhase), paint);
      paint.shader = null;

      final innerGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Colors.white.withOpacity(0.9),
          const Color(0xFFFFEE88).withOpacity(0.4),
          Colors.transparent,
        ],
      );
      final iW = fW * 0.4;
      final iH = fH * 0.55;
      final iX = centerX + flame.offsetX - iW / 2;
      paint.shader = innerGrad.createShader(Rect.fromLTWH(iX, fY - iH, iW, iH));
      canvas.drawPath(_buildFlamePath(iX, fY, iW, iH, fPhase + 0.2), paint);
      paint.shader = null;
    }

    for (int i = 0; i < 5; i++) {
      final ePhase = animPhase + i * 1.3;
      final eX = centerX + sin(ePhase + i) * 20;
      final eY = y - 14 - (ePhase % (pi * 2)) / (pi * 2) * firePitHeight;
      final eOpacity = 1.0 - (ePhase % (pi * 2)) / (pi * 2);
      paint.color = const Color(0xFFFF6600).withOpacity(eOpacity * 0.8);
      canvas.drawCircle(Offset(eX, eY), 2, paint);
    }
  }

  // ─── LIGHTNING ──────────────────────────────────────────────────────────────
  void _paintLightning(Canvas canvas) {
    final paint = Paint();
    final centerX = x + lightningWidth / 2;
    final topY = y - lightningHeight;
    final pulse = (sin(animPhase * 3) + 1) / 2;
    final isFlashing = sin(animPhase * 5) > 0.6;

    paint.color = const Color(0xFF1A1A00);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y - 10, lightningWidth, 10),
        const Radius.circular(4),
      ),
      paint,
    );

    for (int i = 3; i >= 1; i--) {
      paint.color = const Color(0xFFFFFF00).withOpacity((0.05 + pulse * 0.08) * i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - i * 8, topY - i * 4,
              lightningWidth + i * 16, lightningHeight + i * 8),
          Radius.circular(10.0 + i * 2),
        ),
        paint,
      );
    }

    for (int b = 0; b < _bolts.length; b++) {
      final bolt = _bolts[b];
      if (animPhase % (pi / 2) < 0.1) {
        bolt.regenerate(b * 7 + animPhase.toInt());
      }
      final boltPath = bolt.buildPath(centerX, topY, y - 10);

      paint.color = const Color(0xFFAAAAFF).withOpacity(isFlashing ? 0.6 : 0.2);
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = 6;
      paint.strokeCap = StrokeCap.round;
      canvas.drawPath(boltPath, paint);

      paint.color = const Color(0xFFFFFFAA).withOpacity(isFlashing ? 0.8 : 0.4);
      paint.strokeWidth = 3;
      canvas.drawPath(boltPath, paint);

      paint.color = Colors.white.withOpacity(isFlashing ? 1.0 : 0.6);
      paint.strokeWidth = 1.5;
      canvas.drawPath(boltPath, paint);
      paint.style = PaintingStyle.fill;
    }

    if (isFlashing) {
      paint.color = const Color(0xFFFFFF88).withOpacity(0.6);
      canvas.drawCircle(Offset(centerX, y - 10), 12, paint);
    }

    paint.color = const Color(0xFFFFFF00).withOpacity(0.5 + pulse * 0.5);
    canvas.drawCircle(Offset(centerX, topY), 4 + pulse * 2, paint);
  }

  // ─── HELPERS ────────────────────────────────────────────────────────────────
  Path _buildFlamePath(double x, double baseY, double w, double h, double phase) {
    final path = Path();
    final wobble = sin(phase * 1.5) * w * 0.15;
    path.moveTo(x, baseY);
    path.quadraticBezierTo(
      x - w * 0.2 + wobble, baseY - h * 0.4,
      x + w * 0.5 + wobble * 0.5, baseY - h * 0.75,
    );
    path.quadraticBezierTo(
      x + w * 0.8 + wobble, baseY - h * 0.5,
      x + w, baseY,
    );
    path.close();
    return path;
  }
}

class _Flame {
  final double offsetX;
  final double phase;
  final double height;
  final double width;
  _Flame({required this.offsetX, required this.phase,
      required this.height, required this.width});
}

class _LightningBolt {
  final int seed;
  List<Offset> _points = [];

  _LightningBolt({required this.seed}) {
    regenerate(seed);
  }

  void regenerate(int s) {
    final rng = Random(s);
    _points = [];
    const segments = 8;
    for (int i = 0; i <= segments; i++) {
      final t = i / segments;
      final jitter = i == 0 || i == segments ? 0.0 : (rng.nextDouble() - 0.5) * 14;
      _points.add(Offset(jitter, t));
    }
  }

  Path buildPath(double centerX, double topY, double bottomY) {
    final totalH = bottomY - topY;
    final path = Path();
    if (_points.isEmpty) return path;
    path.moveTo(centerX + _points[0].dx, topY);
    for (int i = 1; i < _points.length; i++) {
      final px = centerX + _points[i].dx;
      final py = topY + _points[i].dy * totalH;
      path.lineTo(px, py);
    }
    return path;
  }
}

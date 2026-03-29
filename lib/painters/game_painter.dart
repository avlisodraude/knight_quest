import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import 'dart:ui' as ui;
import '../models/knight.dart';
import '../models/obstacle.dart';

class BackgroundImages {
  static final Map<int, ui.Image> _cache = {};
  static bool _loading = false;

  static Future<void> loadAll() async {
    if (_cache.isNotEmpty || _loading) return;
    _loading = true;
    for (int i = 1; i <= 3; i++) {
      try {
        final data = await rootBundle.load('assets/images/bg_level$i.jpg');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        _cache[i] = frame.image;
      } catch (e) {
        // Falls back to canvas rendering
      }
    }
    _loading = false;
  }

  static ui.Image? get(int level) => _cache[level];
}

class BackgroundLayer {
  final List<_MagicParticle> particles = [];
  final Random random = Random();
  double bgScrollOffset = 0;

  BackgroundLayer(int level) {
    for (int i = 0; i < 10; i++) {
      particles.add(_MagicParticle(
        x: random.nextDouble() * 1200,
        y: random.nextDouble() * 280,
        level: level,
        random: random,
      ));
    }
  }

  void update(double dt, double screenWidth, double gameSpeed, int level) {
    bgScrollOffset += gameSpeed * 0.25 * dt;
    for (final p in particles) {
      p.update(dt, screenWidth);
    }
  }
}

class _MagicParticle {
  double x, y, vx, vy, life, maxLife, size;
  final int level;
  final Random random;

  _MagicParticle({required this.x, required this.y,
      required this.level, required this.random})
      : vx = (random.nextDouble() - 0.5) * 20,
        vy = -10 - random.nextDouble() * 30,
        life = random.nextDouble() * 3,
        maxLife = 3 + random.nextDouble() * 2,
        size = 2 + random.nextDouble() * 3;

  void update(double dt, double screenWidth) {
    x += vx * dt;
    y += vy * dt;
    life += dt;
    if (life > maxLife || x < 0 || x > screenWidth) {
      x = random.nextDouble() * screenWidth;
      y = 200 + random.nextDouble() * 200;
      life = 0;
      maxLife = 3 + random.nextDouble() * 2;
    }
  }

  double get opacity {
    final t = life / maxLife;
    return t < 0.2 ? t / 0.2 : t > 0.8 ? (1 - t) / 0.2 : 1.0;
  }
}

class GamePainter extends CustomPainter {
  final Knight knight;
  final List<Obstacle> obstacles;
  final BackgroundLayer background;
  final int level;
  final double groundY;
  final double progress;

  GamePainter({
    required this.knight,
    required this.obstacles,
    required this.background,
    required this.level,
    required this.groundY,
    required this.progress,
  });

  static const List<Color> groundColors = [
    Color(0xFF2D5A1B),
    Color(0xFF1A1A4E),
    Color(0xFF4A1A00),
  ];

  static const List<List<Color>> fallbackSkyGradients = [
    [Color(0xFF1A0533), Color(0xFF3D1278), Color(0xFF7B2FBE)],
    [Color(0xFF0A0A2E), Color(0xFF1A1A5E), Color(0xFF2E4482)],
    [Color(0xFF3D0000), Color(0xFF7B1A1A), Color(0xFFCC4400)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final idx = (level - 1).clamp(0, 2);
    final bgImage = BackgroundImages.get(level);

    if (bgImage != null) {
      _drawRealBackground(canvas, size, bgImage);
    } else {
      _drawFallbackSky(canvas, size, idx);
    }

    _drawGround(canvas, size, idx);
    _drawObstacles(canvas);
    _drawKnight(canvas);
    _drawProgressDots(canvas, size);
  }

  void _drawRealBackground(Canvas canvas, Size size, ui.Image bgImage) {
    final paint = Paint()..filterQuality = FilterQuality.medium;

    // The scroll offset mod screenWidth gives us our pan position
    final double scrollX = background.bgScrollOffset % size.width;

    // We draw the image twice, side by side, panning left
    // This creates a seamless infinite scroll loop
    //
    // Copy A starts at -scrollX (slides left)
    // Copy B starts at screenWidth - scrollX (just behind copy A)
    // When A fully exits left, B takes its place and A resets

    final src = Rect.fromLTWH(
      0, 0,
      bgImage.width.toDouble(),
      bgImage.height.toDouble(),
    );

    // Copy A
    final dstA = Rect.fromLTWH(
      -scrollX, 0,
      size.width, size.height,
    );
    canvas.drawImageRect(bgImage, src, dstA, paint);

    // Copy B — always directly to the right of Copy A
    final dstB = Rect.fromLTWH(
      size.width - scrollX, 0,
      size.width, size.height,
    );
    canvas.drawImageRect(bgImage, src, dstB, paint);

    // Subtle dark gradient at bottom so ground blends in
    final groundFade = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0.65, 1.0],
      colors: [Colors.transparent, Colors.black.withOpacity(0.5)],
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..shader = groundFade.createShader(
          Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  void _drawFallbackSky(Canvas canvas, Size size, int idx) {
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: fallbackSkyGradients[idx],
    );
    final paint = Paint()
      ..shader = gradient.createShader(
          Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  void _drawGround(Canvas canvas, Size size, int idx) {
    final paint = Paint();
    paint.color = groundColors[idx].withOpacity(0.92);
    canvas.drawRect(
        Rect.fromLTWH(0, groundY, size.width, size.height - groundY), paint);
    paint.color = groundColors[idx];
    canvas.drawRect(Rect.fromLTWH(0, groundY, size.width, 5), paint);
    paint.color = Colors.white.withOpacity(0.06);
    for (double gx = 0; gx < size.width; gx += 36) {
      canvas.drawCircle(Offset(gx, groundY + 3), 2.5, paint);
    }
  }

  void _drawObstacles(Canvas canvas) {
    for (final obs in obstacles) {
      obs.paint(canvas);
    }
  }

  void _drawKnight(Canvas canvas) {
    knight.paint(canvas, false);
  }

  void _drawProgressDots(Canvas canvas, Size size) {
    final paint = Paint();
    for (int i = 0; i < 3; i++) {
      final filled = progress >= (i + 1) / 3;
      paint.color = filled
          ? const Color(0xFFFFD700)
          : Colors.white.withOpacity(0.3);
      canvas.drawCircle(
          Offset(size.width / 2 - 24 + i * 24.0, 18), 7, paint);
    }
  }

  @override
  bool shouldRepaint(GamePainter oldDelegate) => true;
}

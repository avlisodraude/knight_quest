import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;

enum KnightState { idle, running, jumping, falling, hit, celebrating }

class _Sheet {
  final ui.Image img;
  final int frameCount;
  final double frameDur;
  // Computed from actual image
  late final double frameW;
  late final double frameH;

  _Sheet(this.img, this.frameCount, this.frameDur) {
    frameW = img.width / frameCount;
    frameH = img.height.toDouble();
  }
}

class Knight {
  double x;
  double y;
  double groundY;

  double velocityY = 0;
  static const double gravity = 1400.0;
  static const double jumpForce = -620.0;
  static const double doubleJumpForce = -520.0;

  static const double width = 72.0;
  static const double height = 90.0;

  KnightState state = KnightState.idle;
  bool isOnGround = true;
  bool canDoubleJump = false;
  bool hasDoubleJumped = false;
  bool _isMoving = false;
  double _idleTimer = 0;

  int animFrame = 0;
  double animTimer = 0;

  double invincibilityTimer = 0;
  static const double invincibilityDuration = 1.5;
  bool get isInvincible => invincibilityTimer > 0;

  static final Map<KnightState, _Sheet> _sheets = {};
  static bool _loading = false;

  Knight({required this.x, required this.groundY}) : y = groundY;

  static Future<void> loadSprites() async {
    if (_sheets.isNotEmpty || _loading) return;
    _loading = true;

    // (asset path, frameCount, frameDuration)
    final configs = <KnightState, (String, int, double)>{
      KnightState.idle:         ('assets/images/knight_idle.png',        3, 0.22),
      KnightState.running:      ('assets/images/knight_run.png',         4, 0.12),
      KnightState.jumping:      ('assets/images/knight_jump.png',        3, 0.14),
      KnightState.hit:          ('assets/images/knight_hit.png',         3, 0.14),
      KnightState.celebrating:  ('assets/images/knight_celebrate.png',   4, 0.18),
    };

    for (final e in configs.entries) {
      try {
        final data = await rootBundle.load(e.value.$1);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        _sheets[e.key] = _Sheet(frame.image, e.value.$2, e.value.$3);
        debugPrint('Loaded ${e.key}: ${frame.image.width}x${frame.image.height}, '
            'frameW=${frame.image.width / e.value.$2}');
      } catch (err) {
        debugPrint('Failed to load sprite for ${e.key}: $err');
      }
    }
    _loading = false;
  }

  void setMoving(bool moving) => _isMoving = moving;

  void jump() {
    if (isOnGround) {
      velocityY = jumpForce;
      isOnGround = false;
      hasDoubleJumped = false;
      canDoubleJump = true;
      _change(KnightState.jumping);
    } else if (canDoubleJump && !hasDoubleJumped) {
      velocityY = doubleJumpForce;
      hasDoubleJumped = true;
      canDoubleJump = false;
    }
  }

  void _change(KnightState s) {
    if (state != s) {
      state = s;
      animFrame = 0;
      animTimer = 0;
    }
  }

  void update(double dt) {
    if (invincibilityTimer > 0) invincibilityTimer -= dt;

    if (!isOnGround) {
      velocityY += gravity * dt;
      y += velocityY * dt;
      if (velocityY > 0 && state != KnightState.hit) {
        _change(KnightState.falling);
      }
      if (y >= groundY) {
        y = groundY;
        velocityY = 0;
        isOnGround = true;
        canDoubleJump = false;
        hasDoubleJumped = false;
        if (state != KnightState.hit && state != KnightState.celebrating) {
          _change(_isMoving ? KnightState.running : KnightState.idle);
        }
      }
    } else if (state != KnightState.hit && state != KnightState.celebrating) {
      if (_isMoving) {
        _idleTimer = 0;
        _change(KnightState.running);
      } else {
        _idleTimer += dt;
        if (_idleTimer > 0.2) _change(KnightState.idle);
      }
    }

    // Get sheet for current state
    final sheet = _sheet;
    if (sheet == null) return;

    animTimer += dt;
    if (animTimer >= sheet.frameDur) {
      animTimer = 0;
      if (state == KnightState.hit) {
        if (animFrame < sheet.frameCount - 1) animFrame++;
      } else {
        animFrame = (animFrame + 1) % sheet.frameCount;
      }
    }
  }

  // Get the correct sheet for current state (falling uses jumping sheet)
  _Sheet? get _sheet {
    final lookup = state == KnightState.falling ? KnightState.jumping : state;
    return _sheets[lookup] ?? _sheets[KnightState.running];
  }

  void takeHit() {
    if (!isInvincible) {
      _change(KnightState.hit);
      invincibilityTimer = invincibilityDuration;
    }
  }

  void celebrate() => _change(KnightState.celebrating);

  Rect get hitbox => Rect.fromLTWH(
        x + 10, y - height + 8, width - 20, height - 8);

  void paint(Canvas canvas, bool useSprites, {Map<String, dynamic>? sprites}) {
    final isFlashing = isInvincible && (invincibilityTimer * 8).floor().isOdd;
    if (isFlashing) return;

    final sheet = _sheet;
    if (sheet != null) {
      _paintSprite(canvas, sheet);
    } else {
      _paintFallback(canvas);
    }
  }

  void _paintSprite(Canvas canvas, _Sheet sheet) {
    // Clamp frame index to be safe
    final frame = animFrame.clamp(0, sheet.frameCount - 1);

    // Source rect — computed from actual image dimensions
    final src = Rect.fromLTWH(
      frame * sheet.frameW,
      0,
      sheet.frameW,
      sheet.frameH,
    );

    // Destination rect on screen
    final dst = Rect.fromLTWH(
      x - 8,
      y - height - 8,
      width + 16,
      height + 16,
    );

    final paint = Paint()..filterQuality = FilterQuality.medium;

    if (state == KnightState.hit) {
      paint.colorFilter = ColorFilter.mode(
          Colors.red.withOpacity(0.5), BlendMode.srcATop);
    }

    canvas.drawImageRect(sheet.img, src, dst, paint);

    if (state == KnightState.celebrating) {
      final sp = Paint()..color = const Color(0xFFFFD700);
      canvas.drawCircle(Offset(x + width / 2, y - height - 16), 10, sp);
    }
  }

  void _paintFallback(Canvas canvas) {
    final paint = Paint();
    final top = y - height;
    paint.color = const Color(0xFF7B9FCC);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 12, top + 28, 32, 36), const Radius.circular(6)), paint);
    paint.color = const Color(0xFF5A7FA8);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 10, top + 4, 36, 30), const Radius.circular(10)), paint);
    paint.color = const Color(0xFF2C3E50);
    canvas.drawRect(Rect.fromLTWH(x + 16, top + 16, 24, 6), paint);
    paint.color = const Color(0xFFD4AF37);
    canvas.drawRect(Rect.fromLTWH(x + 44, top + 20, 6, 28), paint);
    paint.color = const Color(0xFF5A7FA8);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 12, top + 56, 14, 16), const Radius.circular(4)), paint);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 28, top + 56, 14, 16), const Radius.circular(4)), paint);
  }
}

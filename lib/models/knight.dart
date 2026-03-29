import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import 'dart:ui' as ui;

enum KnightState { idle, running, jumping, falling, hit, celebrating }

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
  double stateTimer = 0;

  double invincibilityTimer = 0;
  static const double invincibilityDuration = 1.5;
  bool get isInvincible => invincibilityTimer > 0;

  static final Map<KnightState, ui.Image> _sheets = {};
  static bool _loading = false;

  // Frame counts per animation
  static const Map<KnightState, int> _frameCounts = {
    KnightState.idle:        3,
    KnightState.running:     4,
    KnightState.jumping:     3,
    KnightState.falling:     3,
    KnightState.hit:         3,
    KnightState.celebrating: 4,
  };

  static const Map<KnightState, double> _frameDurations = {
    KnightState.idle:        0.22,
    KnightState.running:     0.10,
    KnightState.jumping:     0.14,
    KnightState.falling:     0.14,
    KnightState.hit:         0.14,
    KnightState.celebrating: 0.15,
  };

  Knight({required this.x, required this.groundY}) : y = groundY;

  static Future<void> loadSprites() async {
    if (_sheets.isNotEmpty || _loading) return;
    _loading = true;

    final assets = {
      KnightState.idle:        'assets/images/knight_idle.png',
      KnightState.running:     'assets/images/knight_run.png',
      KnightState.jumping:     'assets/images/knight_jump.png',
      KnightState.hit:         'assets/images/knight_hit.png',
      KnightState.celebrating: 'assets/images/knight_celebrate.png',
    };

    for (final e in assets.entries) {
      try {
        final data = await rootBundle.load(e.value);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        _sheets[e.key] = frame.image;
      } catch (err) {
        // falls back to canvas rendering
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
      stateTimer = 0;
    }
  }

  void update(double dt) {
    if (invincibilityTimer > 0) invincibilityTimer -= dt;
    stateTimer += dt;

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
        if (_idleTimer > 0.3) _change(KnightState.idle);
      }
    }

    final maxFrames = _frameCounts[state] ?? 4;
    final dur = _frameDurations[state] ?? 0.12;
    animTimer += dt;
    if (animTimer >= dur) {
      animTimer = 0;
      if (state == KnightState.hit) {
        if (animFrame < maxFrames - 1) animFrame++;
      } else {
        animFrame = (animFrame + 1) % maxFrames;
      }
    }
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

    // falling uses jumping sheet
    final lookupState = state == KnightState.falling ? KnightState.jumping : state;
    final sheet = _sheets[lookupState] ?? _sheets[KnightState.running];

    if (sheet != null) {
      _paintSprite(canvas, sheet);
    } else {
      _paintFallback(canvas);
    }
  }

  void _paintSprite(Canvas canvas, ui.Image sheet) {
    final maxFrames = _frameCounts[state] ?? 4;
    final frame = animFrame.clamp(0, maxFrames - 1);
    // All sheets are single-row: frameW = totalWidth / frameCount
    final frameW = sheet.width / maxFrames;
    final frameH = sheet.height.toDouble();

    final src = Rect.fromLTWH(frame * frameW, 0, frameW, frameH);
    final dst = Rect.fromLTWH(x - 8, y - height - 8, width + 16, height + 16);

    final paint = Paint()..filterQuality = FilterQuality.medium;

    if (state == KnightState.hit) {
      paint.colorFilter = ColorFilter.mode(
          Colors.red.withOpacity(0.5), BlendMode.srcATop);
    }

    canvas.drawImageRect(sheet, src, dst, paint);

    if (state == KnightState.celebrating) {
      final sp = Paint()..color = const Color(0xFFFFD700);
      final sparkAngle = stateTimer * 3;
      for (int i = 0; i < 3; i++) {
        final angle = sparkAngle + i * (pi * 2 / 3);
        canvas.drawCircle(
          Offset(x + width / 2 + cos(angle) * 22, y - height + sin(angle) * 14),
          4, sp,
        );
      }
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

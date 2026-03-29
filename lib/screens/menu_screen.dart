import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;
import 'dart:math';
import '../managers/audio_manager.dart';
import '../managers/score_manager.dart';
import '../painters/game_painter.dart';
import 'game_screen.dart';

// Simple persistent unlock tracker using in-memory state
// Replace with shared_preferences later for true persistence
class LevelProgress {
  static int _highestUnlocked = 1;

  static int get highestUnlocked => _highestUnlocked;

  static bool isUnlocked(int level) => level <= _highestUnlocked;

  static void unlockNext(int completedLevel) {
    if (completedLevel >= _highestUnlocked && completedLevel < 3) {
      _highestUnlocked = completedLevel + 1;
    }
  }
}

class MenuScreen extends StatefulWidget {
  final int? justCompletedLevel;
  const MenuScreen({super.key, this.justCompletedLevel});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with TickerProviderStateMixin {
  final AudioManager audio = AudioManager();

  late AnimationController _floatController;
  late AnimationController _shimmerController;
  late AnimationController _starsController;
  late Animation<double> _floatAnim;
  late Animation<double> _shimmerAnim;
  late Animation<double> _starsAnim;

  final List<_Star> _stars = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();

    // Unlock next level if coming from a completed level
    if (widget.justCompletedLevel != null) {
      LevelProgress.unlockNext(widget.justCompletedLevel!);
    }

    // Float animation for knight icon
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -10, end: 10).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    // Shimmer for title
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _shimmerAnim = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );

    // Stars twinkling
    _starsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
    _starsAnim = Tween<double>(begin: 0, end: 2 * pi).animate(_starsController);

    // Generate background stars
    for (int i = 0; i < 40; i++) {
      _stars.add(_Star(
        x: _random.nextDouble(),
        y: _random.nextDouble() * 0.7,
        size: 1.0 + _random.nextDouble() * 2.5,
        phase: _random.nextDouble() * 2 * pi,
        speed: 0.5 + _random.nextDouble(),
      ));
    }

    audio.init();
    audio.playMenuMusic();
  }

  @override
  void dispose() {
    _floatController.dispose();
    _shimmerController.dispose();
    _starsController.dispose();
    super.dispose();
  }

  void _startLevel(int level) {
    if (!LevelProgress.isUnlocked(level)) return;
    audio.playButton();
    audio.stopMusic();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(startLevel: level),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bgImage = BackgroundImages.get(1); // Use level 1 forest bg for menu

    return Scaffold(
      body: Stack(
        children: [
          // Background image or gradient fallback
          if (bgImage != null)
            _BackgroundImageWidget(image: bgImage)
          else
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0D0020), Color(0xFF2D0050), Color(0xFF5B0EA6)],
                ),
              ),
            ),

          // Dark overlay so text is readable over bg
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.55),
                  Colors.black.withOpacity(0.35),
                  Colors.black.withOpacity(0.65),
                ],
              ),
            ),
          ),

          // Twinkling stars overlay
          AnimatedBuilder(
            animation: _starsAnim,
            builder: (_, __) => CustomPaint(
              size: size,
              painter: _StarsPainter(_stars, _starsAnim.value),
            ),
          ),

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
              children: [
                const SizedBox(height: 16),

                // Floating knight
                AnimatedBuilder(
                  animation: _floatAnim,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _floatAnim.value),
                    child: const Text('⚔️', style: TextStyle(fontSize: 64)),
                  ),
                ),

                const SizedBox(height: 12),

                // Shimmering title
                AnimatedBuilder(
                  animation: _shimmerAnim,
                  builder: (_, __) => ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: const [
                        Color(0xFFFFD700),
                        Color(0xFFFFFFFF),
                        Color(0xFFFFD700),
                        Color(0xFFFF8C00),
                      ],
                      stops: [
                        (_shimmerAnim.value - 0.4).clamp(0.0, 1.0),
                        (_shimmerAnim.value).clamp(0.0, 1.0),
                        (_shimmerAnim.value + 0.4).clamp(0.0, 1.0),
                        1.0,
                      ],
                    ).createShader(bounds),
                    child: const Text(
                      'KNIGHT QUEST',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 5,
                        shadows: [
                          Shadow(color: Color(0xFF9B30FF), blurRadius: 20),
                          Shadow(color: Color(0xFF9B30FF), blurRadius: 40),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 6),

                // Subtitle
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.purple.withOpacity(0.4), width: 1),
                  ),
                  child: const Text(
                    'A Magical Adventure',
                    style: TextStyle(
                      color: Color(0xFFDDB8FF),
                      fontSize: 15,
                      letterSpacing: 3,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Play button
                _buildPlayButton(),

                const SizedBox(height: 24),

                // Level select cards
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 10),
                        child: Text(
                          'SELECT LEVEL',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 11,
                            letterSpacing: 3,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          _buildLevelCard(1, '🌲', 'Enchanted\nForest', const Color(0xFF2D5A1B)),
                          const SizedBox(width: 12),
                          _buildLevelCard(2, '💎', 'Crystal\nCaves', const Color(0xFF1A1A4E)),
                          const SizedBox(width: 12),
                          _buildLevelCard(3, '🌋', "Dragon's\nPeak", const Color(0xFF4A1A00)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // How to play
                _buildHowToPlay(),
                const SizedBox(height: 20),

                // Quit button
                _buildQuitButton(),
                const SizedBox(height: 24),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayButton() {
    return GestureDetector(
      onTap: () => _startLevel(1),
      child: AnimatedBuilder(
        animation: _floatAnim,
        builder: (_, __) {
          final glow = (_floatAnim.value + 10) / 20; // 0..1
          return Container(
            width: 200,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50),
              gradient: const LinearGradient(
                colors: [Color(0xFF9B30FF), Color(0xFF5B0EA6)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF9B30FF).withOpacity(0.4 + glow * 0.3),
                  blurRadius: 20 + glow * 15,
                  spreadRadius: 2 + glow * 3,
                ),
              ],
              border: Border.all(
                  color: Colors.white.withOpacity(0.3 + glow * 0.2), width: 2),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('▶  ', style: TextStyle(color: Colors.white, fontSize: 18)),
                Text(
                  'PLAY',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLevelCard(int level, String emoji, String name, Color baseColor) {
    final unlocked = LevelProgress.isUnlocked(level);
    final isCurrent = level == LevelProgress.highestUnlocked;
    final bgImage = BackgroundImages.get(level);

    return Expanded(
      child: GestureDetector(
        onTap: unlocked ? () => _startLevel(level) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 130,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCurrent
                  ? const Color(0xFFFFD700)
                  : unlocked
                      ? Colors.white.withOpacity(0.3)
                      : Colors.white.withOpacity(0.1),
              width: isCurrent ? 2.5 : 1.5,
            ),
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withOpacity(0.4),
                      blurRadius: 16,
                      spreadRadius: 2,
                    )
                  ]
                : [],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Background image thumbnail
                if (bgImage != null)
                  _LevelCardBackground(image: bgImage)
                else
                  Container(color: baseColor),

                // Dark overlay
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(unlocked ? 0.3 : 0.7),
                        Colors.black.withOpacity(unlocked ? 0.5 : 0.8),
                      ],
                    ),
                  ),
                ),

                // Lock overlay
                if (!unlocked)
                  Container(
                    color: Colors.black.withOpacity(0.5),
                    child: const Center(
                      child: Text('🔒', style: TextStyle(fontSize: 32)),
                    ),
                  ),

                // Content
                if (unlocked)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(emoji,
                                style: const TextStyle(fontSize: 18)),
                            const Spacer(),
                            if (isCurrent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFD700),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'PLAY',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'LEVEL $level',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 9,
                            letterSpacing: 1,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHighScores() {
    final sm = ScoreManager();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [1, 2, 3].map((level) {
                final hs = sm.levelHighScore(level);
                return Column(
                  children: [
                    Text(
                      'LVL $level',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 10,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      hs > 0 ? ScoreManager.format(hs) : '---',
                      style: TextStyle(
                        color: hs > 0 ? const Color(0xFFFFD700) : Colors.white.withOpacity(0.3),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowToPlay() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _howToItem('⬅️➡️', 'Move'),
          _divider(),
          _howToItem('⬆️', 'Jump'),
          _divider(),
          _howToItem('❤️❤️❤️', '3 Lives'),
          _divider(),
          _howToItem('⭐', 'Complete'),
        ],
      ),
    );
  }

  Widget _howToItem(String icon, String label) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white.withOpacity(0.1),
    );
  }

  Widget _buildQuitButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 60),
      child: GestureDetector(
        onTap: () {
          audio.playButton();
          SystemNavigator.pop();
        },
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: Colors.black.withOpacity(0.4),
            border: Border.all(color: Colors.red.withOpacity(0.5), width: 1.5),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('🚪', style: TextStyle(fontSize: 16)),
              SizedBox(width: 8),
              Text(
                'QUIT GAME',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Background image widget
class _BackgroundImageWidget extends StatelessWidget {
  final ui.Image image;
  const _BackgroundImageWidget({required this.image});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BgPainter(image),
      size: MediaQuery.of(context).size,
    );
  }
}

class _BgPainter extends CustomPainter {
  final ui.Image image;
  _BgPainter(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(image, src, dst, Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(_BgPainter old) => false;
}

// Level card background
class _LevelCardBackground extends StatelessWidget {
  final ui.Image image;
  const _LevelCardBackground({required this.image});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BgPainter(image),
    );
  }
}

// Stars painter
class _Star {
  final double x, y, size, phase, speed;
  _Star({required this.x, required this.y, required this.size,
      required this.phase, required this.speed});
}

class _StarsPainter extends CustomPainter {
  final List<_Star> stars;
  final double time;
  _StarsPainter(this.stars, this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final star in stars) {
      final brightness = (sin(time * star.speed + star.phase) + 1) / 2;
      paint.color = Colors.white.withOpacity(0.2 + brightness * 0.6);
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.size * (0.7 + brightness * 0.3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.time != time;
}

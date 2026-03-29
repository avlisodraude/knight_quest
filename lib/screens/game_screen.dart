import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/knight.dart';
import '../models/obstacle.dart';
import '../models/level_config.dart';
import '../managers/audio_manager.dart';
import '../managers/score_manager.dart';
import '../painters/game_painter.dart';
import 'menu_screen.dart';

ObstacleType randomObstacleType(Random random, int level) {
  final available = <ObstacleType>[ObstacleType.boulder, ObstacleType.magicTrap];
  if (level >= 2) available.add(ObstacleType.firePit);
  if (level >= 3) available.add(ObstacleType.lightning);
  return available[random.nextInt(available.length)];
}

enum GameState { playing, paused, levelComplete, gameOver, victory }

class GameScreen extends StatefulWidget {
  final int startLevel;
  const GameScreen({super.key, this.startLevel = 1});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late Knight knight;
  late List<Obstacle> obstacles;
  late BackgroundLayer background;
  late LevelConfig currentLevel;
  late AnimationController _ticker;

  final AudioManager audio = AudioManager();
  final ScoreManager scoreManager = ScoreManager();
  final Random random = Random();

  int lives = 3;
  int currentLevelIndex = 0;
  double levelProgress = 0;
  double obstacleTimer = 0;
  GameState gameState = GameState.playing;

  double groundY = 0;
  double screenWidth = 0;
  double screenHeight = 0;

  DateTime? _lastFrame;

  // Movement state
  bool _movingLeft = false;
  bool _movingRight = false;
  static const double _moveSpeed = 220.0;
  static const double _minX = 20.0;

  @override
  void initState() {
    super.initState();
    currentLevelIndex = widget.startLevel - 1;
    currentLevel = LevelConfig.levels[currentLevelIndex];

    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(days: 1),
    )..addListener(_gameLoop);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initGame();
    });
  }

  void _initGame() {
    final size = MediaQuery.of(context).size;
    screenWidth = size.width;
    screenHeight = size.height;
    groundY = screenHeight * 0.78;

    knight = Knight(x: 80, groundY: groundY);
    obstacles = [];
    scoreManager.startLevel(currentLevel.level);
    background = BackgroundLayer(currentLevel.level);
    levelProgress = 0;
    obstacleTimer = currentLevel.obstacleSpawnInterval;
    _lastFrame = null;
    _movingLeft = false;
    _movingRight = false;

    audio.playLevelMusic(currentLevel.level);
    _ticker.forward();
    setState(() {});
  }

  void _gameLoop() {
    if (gameState != GameState.playing) return;

    final now = DateTime.now();
    if (_lastFrame == null) {
      _lastFrame = now;
      return;
    }
    final dt = (now.difference(_lastFrame!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastFrame = now;

    // Move knight left/right
    knight.setMoving(_movingLeft || _movingRight);
    if (_movingLeft) {
      knight.x = (knight.x - _moveSpeed * dt).clamp(_minX, screenWidth - Knight.width - 20);
    }
    if (_movingRight) {
      knight.x = (knight.x + _moveSpeed * dt).clamp(_minX, screenWidth - Knight.width - 20);
    }

    // Update background
    background.update(dt, screenWidth, currentLevel.groundSpeed, currentLevel.level);

    // Update knight
    knight.update(dt);

    // Update obstacles
    for (final obs in obstacles) {
      obs.update(dt, currentLevel.groundSpeed);
    }
    // Count obstacles the knight successfully dodged
    final beforeCount = obstacles.length;
    obstacles.removeWhere((obs) => obs.x < -100);
    final dodged = beforeCount - obstacles.length;
    for (int i = 0; i < dodged; i++) {
      scoreManager.recordDodge();
    }

    // Spawn obstacles
    obstacleTimer -= dt;
    if (obstacleTimer <= 0) {
      _spawnObstacle();
      obstacleTimer = currentLevel.obstacleSpawnInterval +
          (random.nextDouble() - 0.5) * 0.6;
    }

    // Check collisions
    _checkCollisions();

    // Advance progress
    levelProgress += currentLevel.groundSpeed * dt;
    scoreManager.update(currentLevel.groundSpeed * dt);

    if (levelProgress >= currentLevel.levelLength) {
      _levelComplete();
      return;
    }

    setState(() {});
  }

  void _spawnObstacle() {
    if (obstacles.length >= currentLevel.maxObstaclesOnScreen) return;
    final type = randomObstacleType(random, currentLevel.level);
    final obs = Obstacle(
      x: screenWidth + 20,
      y: groundY,
      type: type,
    );
    obstacles.add(obs);
  }

  void _checkCollisions() {
    if (knight.isInvincible) return;
    for (final obs in obstacles) {
      if (knight.hitbox.overlaps(obs.hitbox)) {
        _knightHit();
        break;
      }
    }
  }

  void _knightHit() {
    knight.takeHit();
    audio.playHit();
    setState(() {
      lives--;
      if (lives <= 0) {
        gameState = GameState.gameOver;
        _ticker.stop();
        audio.stopMusic();
        audio.playGameOver();
      }
    });
  }

  void _levelComplete() {
    knight.celebrate();
    audio.stopMusic();
    audio.playLevelComplete();
    _ticker.stop();
    final bonus = scoreManager.finishLevel(lives);
    setState(() {
      gameState = GameState.levelComplete;
    });
  }

  void _nextLevel() {
    if (currentLevelIndex < LevelConfig.levels.length - 1) {
      currentLevelIndex++;
      currentLevel = LevelConfig.levels[currentLevelIndex];
      lives = 3;
      gameState = GameState.playing;
      _initGame();
    } else {
      setState(() {
        gameState = GameState.victory;
      });
    }
  }

  void _restartLevel() {
    lives = 3;
    gameState = GameState.playing;
    _initGame();
  }

  void _jumpPressed() {
    if (gameState != GameState.playing) return;
    knight.jump();
    audio.playJump();
  }

  void _goToMenu({int? completedLevel}) {
    audio.stopMusic();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => MenuScreen(justCompletedLevel: completedLevel),
      ),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (groundY == 0) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A0533),
        body: Center(child: CircularProgressIndicator(color: Colors.purple)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          CustomPaint(
            painter: GamePainter(
              knight: knight,
              obstacles: obstacles,
              background: background,
              level: currentLevel.level,
              groundY: groundY,
              progress: (levelProgress / currentLevel.levelLength).clamp(0, 1),
            ),
            size: Size(screenWidth, screenHeight),
          ),
          _buildHUD(),
          if (gameState == GameState.playing) _buildControls(),
          if (gameState == GameState.paused) _buildPauseOverlay(),
          if (gameState == GameState.levelComplete) _buildLevelCompleteOverlay(),
          if (gameState == GameState.gameOver) _buildGameOverOverlay(),
          if (gameState == GameState.victory) _buildVictoryOverlay(),
        ],
      ),
    );
  }

  Widget _buildHUD() {
    return Positioned(
      top: 12,
      left: 16,
      right: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: List.generate(3, (i) {
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  i < lives ? '❤️' : '🖤',
                  style: const TextStyle(fontSize: 22),
                ),
              );
            }),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.purple.withOpacity(0.5)),
            ),
            child: Text(
              'Level ${currentLevel.level}: ${currentLevel.levelName}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Row(
            children: [
              _hudButton(audio.isMuted ? '🔕' : '🔊', () {
                audio.toggleMute();
                if (!audio.isMuted) {
                  audio.playLevelMusic(currentLevel.level);
                }
                setState(() {});
              }),
              const SizedBox(width: 8),
              _hudButton('⏸', () {
                setState(() {
                  if (gameState == GameState.playing) {
                    gameState = GameState.paused;
                    _ticker.stop();
                    _movingLeft = false;
                    _movingRight = false;
                  }
                });
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _hudButton(String icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.3)),
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 16))),
      ),
    );
  }

  Widget _buildControls() {
    return Positioned(
      bottom: 30,
      left: 0,
      right: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left & Right on the left side
            Row(
              children: [
                _moveButton('⬅️', 'LEFT',
                    onDown: () => setState(() => _movingLeft = true),
                    onUp: () => setState(() => _movingLeft = false)),
                const SizedBox(width: 16),
                _moveButton('➡️', 'RIGHT',
                    onDown: () => setState(() => _movingRight = true),
                    onUp: () => setState(() => _movingRight = false)),
              ],
            ),
            // Jump on the right side
            _jumpButton(),
          ],
        ),
      ),
    );
  }

  Widget _moveButton(String emoji, String label,
      {required VoidCallback onDown, required VoidCallback onUp}) {
    return GestureDetector(
      onTapDown: (_) => onDown(),
      onTapUp: (_) => onUp(),
      onTapCancel: onUp,
      onLongPressStart: (_) => onDown(),
      onLongPressEnd: (_) => onUp(),
      onLongPressCancel: onUp,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [
            Color(0xFF4A4A8A),
            Color(0xFF2A2A5A),
          ]),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4A4A8A).withOpacity(0.5),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
          border: Border.all(color: Colors.white.withOpacity(0.4), width: 3),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jumpButton() {
    return GestureDetector(
      onTapDown: (_) => _jumpPressed(),
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [
            Color(0xFF9B30FF),
            Color(0xFF5B0EA6),
          ]),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF9B30FF).withOpacity(0.6),
              blurRadius: 20,
              spreadRadius: 4,
            ),
          ],
          border: Border.all(color: Colors.white.withOpacity(0.4), width: 3),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('⬆️', style: TextStyle(fontSize: 28)),
            Text(
              'JUMP',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayBase({required Widget child}) {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(child: child),
    );
  }

  Widget _buildPauseOverlay() {
    return _buildOverlayBase(
      child: _dialogBox(
        title: '⏸ Paused',
        children: [
          _dialogButton('▶ Continue', const Color(0xFF6A0DAD), () {
            setState(() {
              gameState = GameState.playing;
              _lastFrame = null;
              _ticker.forward(from: 0);
            });
          }),
          const SizedBox(height: 12),
          _dialogButton('🏠 Menu', Colors.grey.shade700, () => _goToMenu(completedLevel: currentLevel.level)),
          const SizedBox(height: 12),
          _dialogButton('🚪 Quit Game', Colors.red.shade900, () {
            audio.stopMusic();
            SystemNavigator.pop();
          }),
        ],
      ),
    );
  }

  Widget _buildLevelCompleteOverlay() {
    final isLastLevel = currentLevelIndex == LevelConfig.levels.length - 1;
    final isNewBest = scoreManager.isNewHighScore(currentLevel.level);
    return _buildOverlayBase(
      child: _dialogBox(
        title: '⭐ Level Complete!',
        subtitle: currentLevel.levelName,
        children: [
          // Score display
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  ScoreManager.format(scoreManager.currentScore),
                  style: const TextStyle(
                    color: Color(0xFFFFD700),
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isNewBest)
                  const Text('🏆 NEW BEST!',
                    style: TextStyle(color: Color(0xFFFFD700), fontSize: 12,
                        fontWeight: FontWeight.bold, letterSpacing: 2))
                else
                  Text('Best: ${ScoreManager.format(scoreManager.levelHighScore(currentLevel.level))}',
                    style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _scoreStat('🛡️ Dodged', scoreManager.obstaclesDodged.toString()),
                    _scoreStat('❤️ Lives', lives.toString()),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!isLastLevel) ...[
            _dialogButton('Next Level ➡️', const Color(0xFF6A0DAD), _nextLevel),
            const SizedBox(height: 12),
          ],
          _dialogButton('🔄 Replay', Colors.blueGrey.shade700, _restartLevel),
          const SizedBox(height: 12),
          _dialogButton('🏠 Menu', Colors.grey.shade700, () => _goToMenu(completedLevel: currentLevel.level)),
        ],
      ),
    );
  }

  Widget _scoreStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildGameOverOverlay() {
    return _buildOverlayBase(
      child: _dialogBox(
        title: '💔 Game Over',
        subtitle: 'Don\'t give up, brave knight!',
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  ScoreManager.format(scoreManager.currentScore),
                  style: const TextStyle(
                    color: Color(0xFFFFD700),
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Best: ${ScoreManager.format(scoreManager.levelHighScore(currentLevel.level))}',
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _dialogButton('🔄 Try Again', const Color(0xFF6A0DAD), _restartLevel),
          const SizedBox(height: 12),
          _dialogButton('🏠 Menu', Colors.grey.shade700, () => _goToMenu(completedLevel: currentLevel.level)),
        ],
      ),
    );
  }

  Widget _buildVictoryOverlay() {
    return _buildOverlayBase(
      child: _dialogBox(
        title: '🏆 You Won!',
        subtitle: 'The kingdom is saved!\nBrave knight, you are a hero!',
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Text('TOTAL HIGH SCORE', style: TextStyle(color: Color(0xFFFFD700), fontSize: 11, letterSpacing: 2)),
                const SizedBox(height: 4),
                Text(
                  ScoreManager.format(scoreManager.totalHighScore),
                  style: const TextStyle(color: Color(0xFFFFD700), fontSize: 36, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [1, 2, 3].map((l) => Column(
                    children: [
                      Text('Level $l', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
                      Text(ScoreManager.format(scoreManager.levelHighScore(l)),
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  )).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _dialogButton('🔄 Play Again', const Color(0xFF6A0DAD), () {
            currentLevelIndex = 0;
            currentLevel = LevelConfig.levels[0];
            lives = 3;
            gameState = GameState.playing;
            _initGame();
          }),
          const SizedBox(height: 12),
          _dialogButton('🏠 Menu', Colors.grey.shade700, () => _goToMenu(completedLevel: currentLevel.level)),
        ],
      ),
    );
  }

  Widget _dialogBox({
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    return Container(
      width: 320,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2D0050), Color(0xFF1A0030)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.purple.withOpacity(0.6), width: 2),
        boxShadow: [
          BoxShadow(
              color: Colors.purple.withOpacity(0.4),
              blurRadius: 30,
              spreadRadius: 4),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.7), fontSize: 13)),
            ],
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _dialogButton(String label, Color color, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          elevation: 4,
        ),
        onPressed: () {
          audio.playButton();
          onTap();
        },
        child: Text(label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

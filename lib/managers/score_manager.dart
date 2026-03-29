// score_manager.dart
//
// Tracks current score, high scores per level, and total high score.
// Uses shared_preferences for persistence when available.
// Falls back to in-memory storage if package not added yet.
//
// TO ENABLE PERSISTENCE:
// 1. Add to pubspec.yaml dependencies:
//      shared_preferences: ^2.2.2
// 2. Uncomment the shared_preferences code blocks below

// import 'package:shared_preferences/shared_preferences.dart';

class ScoreManager {
  static final ScoreManager _instance = ScoreManager._internal();
  factory ScoreManager() => _instance;
  ScoreManager._internal();

  // Current game session
  int _currentScore = 0;
  int _obstaclesDodged = 0;
  double _distanceTraveled = 0;
  int _currentLevel = 1;

  // High scores — in-memory (replace with shared_preferences for persistence)
  final Map<int, int> _levelHighScores = {1: 0, 2: 0, 3: 0};
  int _totalHighScore = 0;

  // Score multipliers
  static const int _pointsPerMeter = 1;
  static const int _pointsPerDodge = 50;
  static const int _livesBonus = 200; // bonus per remaining life at end

  // ─── GETTERS ────────────────────────────────────────────────────────────────
  int get currentScore => _currentScore;
  int get obstaclesDodged => _obstaclesDodged;
  int get totalHighScore => _totalHighScore;
  Map<int, int> get levelHighScores => Map.unmodifiable(_levelHighScores);

  int levelHighScore(int level) => _levelHighScores[level] ?? 0;
  bool isNewHighScore(int level) => _currentScore > (_levelHighScores[level] ?? 0);

  // ─── SESSION CONTROL ────────────────────────────────────────────────────────
  void startLevel(int level) {
    _currentLevel = level;
    _currentScore = 0;
    _obstaclesDodged = 0;
    _distanceTraveled = 0;
  }

  void update(double distanceDelta) {
    _distanceTraveled += distanceDelta;
    // 1 point per 10 pixels traveled
    _currentScore = (_distanceTraveled * _pointsPerMeter / 10).floor()
        + _obstaclesDodged * _pointsPerDodge;
  }

  void recordDodge() {
    _obstaclesDodged++;
    _currentScore = (_distanceTraveled * _pointsPerMeter / 10).floor()
        + _obstaclesDodged * _pointsPerDodge;
  }

  // Call when level is completed to add life bonus
  int finishLevel(int livesRemaining) {
    final bonus = livesRemaining * _livesBonus;
    _currentScore += bonus;
    _saveHighScore();
    return bonus;
  }

  void _saveHighScore() {
    // Per-level high score
    if (_currentScore > (_levelHighScores[_currentLevel] ?? 0)) {
      _levelHighScores[_currentLevel] = _currentScore;
    }
    // Total high score
    if (_currentScore > _totalHighScore) {
      _totalHighScore = _currentScore;
    }
    // Uncomment for persistence:
    // _persist();
  }

  // Reset all high scores
  void resetHighScores() {
    _levelHighScores.updateAll((key, value) => 0);
    _totalHighScore = 0;
  }

  // Format score nicely: 12345 -> "12,345"
  static String format(int score) {
    final str = score.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(',');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }
}

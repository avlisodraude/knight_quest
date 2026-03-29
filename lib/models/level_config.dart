class LevelConfig {
  final int level;
  final double groundSpeed;
  final double obstacleSpawnInterval; // seconds between obstacles
  final int maxObstaclesOnScreen;
  final String levelName;
  final String backgroundDescription;

  const LevelConfig({
    required this.level,
    required this.groundSpeed,
    required this.obstacleSpawnInterval,
    required this.maxObstaclesOnScreen,
    required this.levelName,
    required this.backgroundDescription,
  });

  static const List<LevelConfig> levels = [
    LevelConfig(
      level: 1,
      groundSpeed: 180.0,
      obstacleSpawnInterval: 2.8,
      maxObstaclesOnScreen: 1,
      levelName: 'The Enchanted Forest',
      backgroundDescription: 'A peaceful magical forest with glowing mushrooms',
    ),
    LevelConfig(
      level: 2,
      groundSpeed: 260.0,
      obstacleSpawnInterval: 2.0,
      maxObstaclesOnScreen: 2,
      levelName: 'The Crystal Caves',
      backgroundDescription: 'Dark sparkling caves filled with magic crystals',
    ),
    LevelConfig(
      level: 3,
      groundSpeed: 340.0,
      obstacleSpawnInterval: 1.4,
      maxObstaclesOnScreen: 3,
      levelName: 'The Dragon\'s Peak',
      backgroundDescription: 'A fiery mountain top with swirling magic',
    ),
  ];

  // Distance to travel to complete a level (in pixels)
  double get levelLength => 8000.0 + (level - 1) * 3000.0;
}

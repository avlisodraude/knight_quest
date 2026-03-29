import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/knight.dart';
import 'models/obstacle.dart';
import 'painters/game_painter.dart';
import 'screens/menu_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // Preload all assets
  await Future.wait([
    Knight.loadSprites(),
    Obstacle.loadSprites(),
    BackgroundImages.loadAll(),
  ]);

  runApp(const KnightQuestApp());
}

class KnightQuestApp extends StatelessWidget {
  const KnightQuestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Knight Quest',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6A0DAD)),
      ),
      home: const MenuScreen(),
    );
  }
}

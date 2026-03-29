# ⚔️ Knight Quest — Flutter Game

A magical side-scrolling jumping game for young kids (5–7).
Built with Flutter. Runs on iOS and Android.

---

## 📁 Project Structure

```
lib/
  main.dart                    ← App entry point (landscape mode)
  models/
    knight.dart                ← Player character + jump physics
    obstacle.dart              ← Boulder & magic trap logic
    level_config.dart          ← Speed & difficulty per level
  managers/
    audio_manager.dart         ← Music & sound effects
  painters/
    game_painter.dart          ← Canvas rendering (background, ground, etc.)
  screens/
    menu_screen.dart           ← Main menu
    game_screen.dart           ← Game loop + HUD + overlays
```

---

## 🚀 Getting Started

### 1. Install Flutter
Download from: https://docs.flutter.dev/get-started/install

### 2. Create the project
```bash
flutter create knight_quest
cd knight_quest
```

### 3. Replace the generated files with the provided source files

### 4. Run the game
```bash
# On Android emulator or device
flutter run

# On iOS simulator (Mac only)
flutter run -d iPhone
```

---

## 🎮 Game Features

- **3 levels** with increasing speed and obstacles
- **3 lives** system
- **Jump button** (tap to jump, double-jump supported!)
- **2 obstacle types**: rolling boulders & magic traps
- **Level themes**: Enchanted Forest → Crystal Caves → Dragon's Peak
- **Pause, mute, and level select** from menu
- **Victory screen** after completing all 3 levels

---

## 🎨 Free Image Assets (Sprites)

The game currently draws everything with Flutter Canvas (no images needed to run).
When you're ready to add proper sprites, use these free sources:

### Characters & Enemies
- **Kenney.nl** (best quality, no attribution needed):
  - https://kenney.nl/assets/tiny-dungeon (knight, enemies, tiles)
  - https://kenney.nl/assets/rpg-urban-pack
- **itch.io free assets**:
  - https://itch.io/game-assets/free/tag-fantasy
  - Search: "knight sprite sheet flutter"

### Backgrounds
- https://craftpix.net/freebies/ (free fantasy backgrounds)
- https://opengameart.org/content/forest-background (enchanted forest)
- https://opengameart.org/content/cave-background

### How to add sprites:
1. Download sprite sheets (PNG format)
2. Place in `assets/images/`
3. Declare in `pubspec.yaml` under `flutter > assets`
4. Load with `Image.asset()` or Flutter's `Canvas.drawImage()`

---

## 🎵 Free Audio Assets

### Background Music
- https://opengameart.org/content/fantasy-game-bgm (3 tracks, perfect match)
- https://freemusicarchive.org (search: fantasy, adventure)
- https://www.zapsplat.com/sound-effect-category/game-music/

### Sound Effects
- https://kenney.nl/assets/interface-sounds (buttons, UI)
- https://freesound.org:
  - Search "jump game" → sfx_jump.wav
  - Search "boulder roll" → sfx_boulder.wav
  - Search "magic zap" → sfx_trap.wav
  - Search "game over jingle" → sfx_game_over.wav
  - Search "level complete fanfare" → sfx_level_complete.wav

### Setup audio:
1. Add `audioplayers: ^5.2.1` to `pubspec.yaml`
2. Download audio files, place in `assets/audio/`
3. Uncomment the code in `audio_manager.dart`

---

## 📱 Publishing

### Android (Google Play)
- One-time fee: **€25**
- https://play.google.com/console

### iOS (App Store)
- Annual fee: **€99/year**
- Requires a Mac with Xcode
- https://developer.apple.com/programs/

---

## 🔧 Customization Tips

- **Change level speed**: Edit `groundSpeed` in `level_config.dart`
- **Add more levels**: Add entries to the `levels` list in `level_config.dart`
- **New obstacle type**: Add a new `ObstacleType` in `obstacle.dart`
- **Change knight color**: Edit `_paintFallback()` in `knight.dart`
- **Add a high score**: Use the `shared_preferences` package to persist scores

---

## 🧒 Kid-Friendly Design Choices

- Large, bright jump button (easy to tap)
- No in-app purchases or ads
- Forgiving invincibility after getting hit (1.5 seconds)
- Double-jump supported for extra fun
- Cheerful victory screen with emoji celebration

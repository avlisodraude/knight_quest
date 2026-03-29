import 'package:audioplayers/audioplayers.dart';

class AudioManager {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();

  bool _isMuted = false;
  bool get isMuted => _isMuted;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _bgmPlayer.setVolume(0.6);
    await _sfxPlayer.setVolume(1.0);
  }

  // ─── MUSIC ──────────────────────────────────────────────────────────────────

  Future<void> playMenuMusic() async {
    if (_isMuted) return;
    try {
      await _bgmPlayer.stop();
      await _bgmPlayer.play(AssetSource('audio/bgm_menu.mp3'));
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    } catch (_) {}
  }

  Future<void> playLevelMusic(int level) async {
    if (_isMuted) return;
    try {
      await _bgmPlayer.stop();
      final tracks = {
        1: 'audio/bgm_level1.ogg',
        2: 'audio/bgm_level2.ogg',
        3: 'audio/bgm_level3.wav',
      };
      final track = tracks[level] ?? tracks[1]!;
      await _bgmPlayer.play(AssetSource(track));
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    } catch (_) {}
  }

  Future<void> stopMusic() async {
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  // ─── SFX ────────────────────────────────────────────────────────────────────
  // Sound effects use silent fallbacks until wav files are added
  // To add SFX: download files from freesound.org or kenney.nl
  // and place in assets/audio/ with these exact names

  Future<void> playJump() async {
    if (_isMuted) return;
    await _playSfx('audio/sfx_jump.wav');
  }

  Future<void> playHit() async {
    if (_isMuted) return;
    await _playSfx('audio/sfx_hit.wav');
  }

  Future<void> playGameOver() async {
    if (_isMuted) return;
    await _playSfx('audio/sfx_game_over.wav');
  }

  Future<void> playLevelComplete() async {
    if (_isMuted) return;
    await _playSfx('audio/sfx_level_complete.wav');
  }

  Future<void> playButton() async {
    if (_isMuted) return;
    await _playSfx('audio/sfx_button.wav');
  }

  Future<void> _playSfx(String asset) async {
    try {
      await _sfxPlayer.play(AssetSource(asset));
    } catch (_) {
      // SFX file not found — silently skip
    }
  }

  // ─── CONTROLS ───────────────────────────────────────────────────────────────

  void toggleMute() {
    _isMuted = !_isMuted;
    if (_isMuted) {
      stopMusic();
    }
  }

  void dispose() {
    _bgmPlayer.dispose();
    _sfxPlayer.dispose();
  }
}

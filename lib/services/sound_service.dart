import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Звуки приложения: эффекты (шелест и звон при открытии карты) и фоновая
/// музыка. Все звуки созданы специально для приложения. Любой сбой звука
/// игнорируется: приложение должно работать и без него.
class SoundService with WidgetsBindingObserver {
  SoundService._();
  static final SoundService instance = SoundService._();

  static const _kEffects = 'sound_effects_on';
  static const _kMusic = 'sound_music_on';

  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _flip = AudioPlayer();
  final AudioPlayer _chime = AudioPlayer();

  bool _effectsOn = true;
  bool _musicOn = false;
  bool _musicStarted = false;
  bool _ready = false;

  bool get effectsOn => _effectsOn;
  bool get musicOn => _musicOn;

  Future<void> load() async {
    if (_ready) return;
    _ready = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _effectsOn = prefs.getBool(_kEffects) ?? true;
      _musicOn = prefs.getBool(_kMusic) ?? false;
      // Наши звуки не должны останавливать музыку из других приложений.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.35);
      WidgetsBinding.instance.addObserver(this);
      if (_musicOn) await _startMusic();
    } catch (_) {}
  }

  Future<void> _startMusic() async {
    try {
      if (_musicStarted) {
        await _music.resume();
      } else {
        await _music.play(AssetSource('audio/ambient.wav'));
        _musicStarted = true;
      }
    } catch (_) {}
  }

  Future<void> setEffects(bool on) async {
    _effectsOn = on;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kEffects, on);
    } catch (_) {}
  }

  Future<void> setMusic(bool on) async {
    _musicOn = on;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kMusic, on);
    } catch (_) {}
    if (on) {
      await _startMusic();
    } else {
      try {
        await _music.pause();
      } catch (_) {}
    }
  }

  /// Шелест карты при переворачивании.
  Future<void> playFlip() async {
    if (!_effectsOn) return;
    try {
      await _flip.stop();
      await _flip.play(AssetSource('audio/flip.wav'), volume: 0.7);
    } catch (_) {}
  }

  /// Хрустальный звон при открытии карты.
  Future<void> playChime() async {
    if (!_effectsOn) return;
    try {
      await _chime.stop();
      await _chime.play(AssetSource('audio/chime.wav'), volume: 0.6);
    } catch (_) {}
  }

  /// Музыка не играет, пока приложение свёрнуто.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_musicOn || !_musicStarted) return;
    if (state == AppLifecycleState.paused) {
      _music.pause().catchError((_) {});
    } else if (state == AppLifecycleState.resumed) {
      _music.resume().catchError((_) {});
    }
  }
}

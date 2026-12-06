import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../state/app_state.dart';

enum Music { menu, game, celebrate }

/// All audio is original, generated for this project and bundled offline.
class AudioService with WidgetsBindingObserver {
  AudioService._();
  static final AudioService instance = AudioService._();

  final AudioPlayer _music = AudioPlayer(playerId: 'music');
  final List<AudioPlayer> _pool = List.generate(5, (i) => AudioPlayer(playerId: 'sfx$i'));
  int _next = 0;
  Music? _current;
  bool _inBackground = false;

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    await _music.setReleaseMode(ReleaseMode.loop);
    await _music.setVolume(0.45);
    for (final p in _pool) {
      await p.setReleaseMode(ReleaseMode.stop);
    }
  }

  AppState get _s => AppState.instance;

  Future<void> sfx(String name, {double volume = 0.8}) async {
    if (!_s.sound || _inBackground) return;
    try {
      final p = _pool[_next];
      _next = (_next + 1) % _pool.length;
      await p.stop();
      await p.setVolume(name == 'key' ? 0.5 : volume);
      await p.play(AssetSource('audio/$name.mp3'));
    } catch (_) {}
  }

  Future<void> play(Music? m) async {
    final changed = m != _current;
    _current = m;
    try {
      if (m == null || !_s.music || _inBackground) {
        await _music.pause();
        return;
      }
      if (changed || _music.state != PlayerState.playing) {
        if (changed) {
          await _music.stop();
          await _music.setSource(AssetSource('audio/music_${m.name}.mp3'));
        }
        await _music.resume();
      }
    } catch (_) {}
  }

  Future<void> refresh() => play(_current);

  void haptic([bool strong = false]) {
    if (strong) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _inBackground = false;
      refresh();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive || state == AppLifecycleState.hidden) {
      _inBackground = true;
      _music.pause();
      for (final p in _pool) {
        p.stop();
      }
    }
  }
}

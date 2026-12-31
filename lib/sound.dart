import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'journal.dart';

class Sound with WidgetsBindingObserver {
  static final instance = Sound();
  Journal? _book;
  AudioPlayer? _bg, _fx;
  bool _playing = false, _ready = !kIsWeb, _visible = true;
  void attach(Journal book) {
    _book = book;
    WidgetsBinding.instance.addObserver(this);
    sync();
  }

  void gesture() {
    if (!_ready || (!_playing && _book?.music == true)) {
      _ready = true;
      sync();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    sync();
  }

  Future<void> sync() async {
    if (_book == null || !_ready) return;
    final play = _visible && _book!.music;
    if (play == _playing) return;
    _playing = play;
    try {
      if (play) {
        final p = _bg ??= AudioPlayer();
        await p.setReleaseMode(ReleaseMode.loop);
        if (_playing) {
          await p.play(
            AssetSource('audio/walk.wav', mimeType: 'audio/wav'),
            volume: .26,
          );
        }
        if (!_playing) await p.pause();
      } else {
        await _bg?.pause();
      }
    } catch (e) {
      _playing = false;
      debugPrint('Music: $e');
    }
  }

  Future<void> cue(String name) async {
    if (_book?.effects != true) return;
    try {
      final p = _fx ??= AudioPlayer();
      await p.stop();
      await p.play(
        AssetSource('audio/$name.wav', mimeType: 'audio/wav'),
        volume: .85,
      );
    } catch (e) {
      debugPrint('Effect: $e');
    }
  }
}

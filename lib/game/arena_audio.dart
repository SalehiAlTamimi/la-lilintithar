import 'package:flutter_soloud/flutter_soloud.dart';

/// One-shot attack clips. A few voices at a time, and the same clip will not
/// restart if it just began, so a crowd of units does not stack into noise.
class ArenaAudio {
  ArenaAudio._();

  static final instance = ArenaAudio._();
  static const _tests = bool.fromEnvironment('FLUTTER_TEST');

  final SoLoud _soloud = SoLoud.instance;
  final Map<String, AudioSource> _clips = {};
  final Map<String, DateTime> _recent = {};
  var _voices = 0;
  Future<void>? _opening;

  void play(String id) {
    if (_tests || id.isEmpty) return;
    final now = DateTime.now();
    final last = _recent[id];
    if (last != null && now.difference(last).inMilliseconds < 90) return;
    if (_voices >= 4) return;
    _recent[id] = now;
    _voices++;
    _start(id).whenComplete(() => _voices = _voices > 0 ? _voices - 1 : 0);
  }

  Future<void> _start(String id) async {
    try {
      _opening ??= _soloud.init(lowLatency: true);
      await _opening;
    } catch (_) {
      // Let the next play retry init. A single failure must not mute the match.
      _opening = null;
      return;
    }
    try {
      final path = id == 'deploy' || id == 'hit' ? 'assets/arena/sfx/$id.wav' : 'assets/arena/sfx/$id.ogg';
      final clip = _clips[id] ??= await _soloud.loadAsset(path);
      _soloud.play(clip, volume: 0.55);
      await Future<void>.delayed(const Duration(milliseconds: 420));
    } catch (_) {
      _clips.remove(id);
    }
  }
}

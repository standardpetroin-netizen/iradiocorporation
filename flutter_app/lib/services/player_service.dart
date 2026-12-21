import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models.dart';

/// Wraps just_audio so every screen shares one live stream.
class PlayerService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();
  Channel? _channel;
  String? _error;

  PlayerService() {
    _player.playerStateStream.listen((_) => notifyListeners());
  }

  Channel? get channel => _channel;
  bool get hasChannel => _channel != null;
  bool get isPlaying => _player.playing;
  String? get error => _error;

  bool isCurrent(Channel ch) => _channel?.id == ch.id;

  Future<void> toggle(Channel ch) async {
    if (isCurrent(ch)) {
      if (_player.playing) {
        await _player.pause();
      } else {
        await _player.play();
      }
      notifyListeners();
      return;
    }
    await play(ch);
  }

  Future<void> play(Channel ch) async {
    _channel = ch;
    _error = null;
    notifyListeners();
    try {
      await _player.setUrl(ch.streamUrl);
      await _player.play();
    } catch (_) {
      _error = 'This stream is not responding right now. Try another station.';
    }
    notifyListeners();
  }

  Future<void> stop() async {
    await _player.stop();
    _channel = null;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}

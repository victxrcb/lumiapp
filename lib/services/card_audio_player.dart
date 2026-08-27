import 'package:audioplayers/audioplayers.dart';

abstract interface class CardAudioPlayer {
  Future<void> playAsset(String assetPath);

  Future<void> stop();

  Future<void> dispose();
}

class SilentCardAudioPlayer implements CardAudioPlayer {
  const SilentCardAudioPlayer();

  @override
  Future<void> playAsset(String assetPath) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class DeviceCardAudioPlayer implements CardAudioPlayer {
  DeviceCardAudioPlayer({AudioPlayer? player})
    : _player = player ?? AudioPlayer();

  static const _flutterAssetsPrefix = 'assets/';

  final AudioPlayer _player;
  int _requestId = 0;
  bool _isDisposed = false;

  @override
  Future<void> playAsset(String assetPath) async {
    if (_isDisposed) return;

    final requestId = ++_requestId;
    await _player.stop();
    if (_isDisposed || requestId != _requestId) return;

    final sourcePath = assetPath.startsWith(_flutterAssetsPrefix)
        ? assetPath.substring(_flutterAssetsPrefix.length)
        : assetPath;
    await _player.play(AssetSource(sourcePath));
  }

  @override
  Future<void> stop() async {
    if (_isDisposed) return;
    _requestId++;
    await _player.stop();
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _requestId++;
    await _player.dispose();
  }
}

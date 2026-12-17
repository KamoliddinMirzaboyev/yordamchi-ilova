import 'package:flutter/services.dart';

/// Plays 16-bit mono PCM through the speaker.
abstract interface class PcmPlayer {
  /// Completes when the sound has finished (or was stopped).
  Future<void> play(Uint8List pcm16, int sampleRate);
  Future<void> stop();
}

class MethodChannelPcmPlayer implements PcmPlayer {
  static const _channel = MethodChannel('uz.yordamchi/background');

  @override
  Future<void> play(Uint8List pcm16, int sampleRate) async {
    try {
      await _channel.invokeMethod<bool>('playPcm', {
        'pcm': pcm16,
        'rate': sampleRate,
      });
    } on PlatformException {
      // nothing to do: the answer is also on the screen
    } on MissingPluginException {
      // nothing to do
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stopPcm');
    } on PlatformException {
      // nothing to do
    } on MissingPluginException {
      // nothing to do
    }
  }
}

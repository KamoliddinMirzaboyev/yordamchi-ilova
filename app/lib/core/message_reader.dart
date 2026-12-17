import 'package:flutter/services.dart';

/// A chat or SMS notification that arrived on the phone.
class IncomingMessage {
  const IncomingMessage({
    required this.packageName,
    required this.appLabel,
    required this.sender,
    required this.text,
    required this.timeMs,
    this.isSms = false,
  });

  final String packageName;
  final String appLabel;
  final String sender;
  final String text;
  final int timeMs;

  /// Came from the phone's SMS app.
  final bool isSms;
}

/// Reads message notifications (needs the user to allow notification access once).
/// No READ_SMS is used: only what the notification shade shows is visible.
abstract interface class MessageReader {
  Future<bool> isEnabled();
  Future<void> openSettings();

  /// Newest first.
  Future<List<IncomingMessage>> recent();
}

class MethodChannelMessageReader implements MessageReader {
  static const _channel = MethodChannel('uz.yordamchi/background');

  @override
  Future<bool> isEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('listenerEnabled') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<bool>('openListenerSettings');
    } on PlatformException {
      // nothing to do
    } on MissingPluginException {
      // nothing to do
    }
  }

  @override
  Future<List<IncomingMessage>> recent() async {
    try {
      final raw = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'messages',
      );
      return [
        for (final m in raw ?? const <Map<Object?, Object?>>[])
          IncomingMessage(
            packageName: '${m['package']}',
            appLabel: '${m['app']}',
            sender: '${m['sender']}',
            text: '${m['text']}',
            timeMs: (m['time'] as num?)?.toInt() ?? 0,
            isSms: m['isSms'] == true,
          ),
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}

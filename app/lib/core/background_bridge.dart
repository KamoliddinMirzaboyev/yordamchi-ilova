import 'dart:async';

import 'package:flutter/services.dart';

enum BeepKind { start, done, error }

/// The Dart side of the Android foreground service (android/.../AssistantService.kt).
/// Everything is a no-op where the native side is missing (tests, desktop).
abstract interface class BackgroundBridge {
  /// Where a voice command was requested from: "notification", "tile", "headset".
  Stream<String> get triggers;

  /// Starts the foreground service. Needs the microphone permission. Returns false on failure.
  Future<bool> startService();

  Future<void> stopService();

  Future<bool> isRunning();

  /// Text of the persistent notification (also what the lock screen shows).
  Future<void> updateStatus({required String title, required String text});

  Future<void> beep(BeepKind kind);

  /// Opens the system list where the user can exempt the app from battery optimization.
  Future<void> openBatterySettings();
}

class MethodChannelBackgroundBridge implements BackgroundBridge {
  MethodChannelBackgroundBridge() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'trigger') {
        _triggers.add(call.arguments as String? ?? 'unknown');
      }
    });
  }

  static const _channel = MethodChannel('uz.yordamchi/background');
  final _triggers = StreamController<String>.broadcast();

  @override
  Stream<String> get triggers => _triggers.stream;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> startService() async {
    try {
      return await _call<bool>('startService') ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> stopService() => _call<void>('stopService');

  @override
  Future<bool> isRunning() async => await _call<bool>('isRunning') ?? false;

  @override
  Future<void> updateStatus({required String title, required String text}) =>
      _call<void>('updateStatus', {'title': title, 'text': text});

  @override
  Future<void> beep(BeepKind kind) => _call<void>('beep', {'kind': kind.name});

  @override
  Future<void> openBatterySettings() => _call<void>('openBatterySettings');
}

import 'dart:async';

import 'package:flutter/services.dart';

/// Look of the card over other apps.
enum OverlayMode { listening, thinking, result, error }

/// The Dart side of the Android foreground service (android/.../AssistantService.kt).
/// Everything is a no-op where the native side is missing (tests, desktop).
abstract interface class BackgroundBridge {
  /// Where a voice command was requested from: "notification", "tile", "headset".
  Stream<String> get triggers;

  /// The user tapped the card over other apps or anywhere outside it.
  Stream<void> get dismissals;

  /// A heartbeat from the foreground service every few seconds (the assistant's watchdog).
  Stream<void> get ticks;

  /// The user pressed "Stop" in the notification: the service is gone and listening must be off.
  Stream<void> get stopPressed;

  /// Starts the foreground service. Needs the microphone permission. Returns false on failure.
  Future<bool> startService();

  Future<void> stopService();

  Future<bool> isRunning();

  /// Text of the persistent notification (also what the lock screen shows).
  Future<void> updateStatus({required String title, required String text});

  /// The wake word was heard with the screen off or locked: light the screen and show the
  /// assistant over the lock screen. Does nothing while the phone is in use.
  Future<void> wakeScreen();

  /// Another app is recording right now and Android gives it the microphone (a call, a voice
  /// message, a video). Our microphone then only gets silence: wait instead of taking it back.
  Future<bool> otherAppRecording();

  /// The phone's last known position `[lat, lon]` (needs the location permission), or null.
  Future<List<double>?> lastLocation();

  /// Opens the system list where the user can exempt the app from battery optimization.
  Future<void> openBatterySettings();

  /// The app is exempt from battery optimisation (it may keep listening in the background).
  Future<bool> isIgnoringBattery();

  /// Shows the system dialog that exempts the app from battery optimisation.
  Future<void> requestIgnoreBattery();

  /// "Display over other apps" granted: the assistant card can be shown.
  Future<bool> canShowOverlay();

  Future<void> openOverlaySettings();

  /// Shows or updates the small card over other apps.
  Future<void> overlayShow({
    required String status,
    required String text,
    required OverlayMode mode,
  });

  /// Microphone level 0..1 for the card's animation.
  Future<void> overlayLevel(double level);

  Future<void> overlayHide();
}

class MethodChannelBackgroundBridge implements BackgroundBridge {
  MethodChannelBackgroundBridge() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'trigger') {
        _triggers.add(call.arguments as String? ?? 'unknown');
      } else if (call.method == 'overlayDismissed') {
        _dismissals.add(null);
      } else if (call.method == 'tick') {
        _ticks.add(null);
      } else if (call.method == 'stopped') {
        _stopPressed.add(null);
      }
    });
  }

  static const _channel = MethodChannel('uz.yordamchi/background');
  final _triggers = StreamController<String>.broadcast();
  final _dismissals = StreamController<void>.broadcast();
  final _ticks = StreamController<void>.broadcast();
  final _stopPressed = StreamController<void>.broadcast();

  @override
  Stream<String> get triggers => _triggers.stream;

  @override
  Stream<void> get ticks => _ticks.stream;

  @override
  Stream<void> get stopPressed => _stopPressed.stream;

  @override
  Stream<void> get dismissals => _dismissals.stream;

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
  Future<void> wakeScreen() => _call<void>('wakeScreen');

  @override
  Future<List<double>?> lastLocation() async {
    try {
      final r = await _call<List<Object?>>('lastLocation');
      if (r == null || r.length < 2) {
        return null;
      }
      return [(r[0]! as num).toDouble(), (r[1]! as num).toDouble()];
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> otherAppRecording() async {
    try {
      return await _call<bool>('otherAppRecording') ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> openBatterySettings() => _call<void>('openBatterySettings');

  @override
  Future<bool> isIgnoringBattery() async =>
      await _call<bool>('isIgnoringBattery') ?? false;

  @override
  Future<void> requestIgnoreBattery() => _call<void>('requestIgnoreBattery');

  @override
  Future<bool> canShowOverlay() async =>
      await _call<bool>('canShowOverlay') ?? false;

  @override
  Future<void> openOverlaySettings() => _call<void>('openOverlaySettings');

  @override
  Future<void> overlayShow({
    required String status,
    required String text,
    required OverlayMode mode,
  }) => _call<void>('overlayShow', {
    'status': status,
    'text': text,
    'mode': mode.name,
  });

  @override
  Future<void> overlayLevel(double level) =>
      _call<void>('overlayLevel', {'level': level});

  @override
  Future<void> overlayHide() => _call<void>('overlayHide');
}

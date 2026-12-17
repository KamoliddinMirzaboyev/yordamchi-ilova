import 'package:flutter/services.dart';
import 'package:nlu/nlu.dart' show SystemTarget;

enum LockResult { done, needsAdmin, failed }

/// Flashlight, system panels and screen lock.
abstract interface class SystemControls {
  Future<bool> flashlight({required bool on});

  /// Android does not let apps switch Wi-Fi, Bluetooth or the hotspot: opens the system panel.
  Future<bool> openPanel(SystemTarget target);

  Future<LockResult> lock();

  /// The lock permission is active.
  Future<bool> isAdminActive();

  /// Opens the system screen that activates the lock permission (one tap for the user).
  Future<bool> requestAdmin();
}

class MethodChannelSystemControls implements SystemControls {
  static const _channel = MethodChannel('uz.yordamchi/background');

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> flashlight({required bool on}) async =>
      await _call<bool>('flashlight', {'on': on}) ?? false;

  @override
  Future<bool> openPanel(SystemTarget target) async =>
      await _call<bool>('openPanel', {'kind': target.name}) ?? false;

  @override
  Future<LockResult> lock() async => switch (await _call<String>('lock')) {
    'done' => LockResult.done,
    'needsAdmin' => LockResult.needsAdmin,
    _ => LockResult.failed,
  };

  @override
  Future<bool> isAdminActive() async =>
      await _call<bool>('adminActive') ?? false;

  @override
  Future<bool> requestAdmin() async =>
      await _call<bool>('requestAdmin') ?? false;
}

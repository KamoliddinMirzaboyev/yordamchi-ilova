import 'dart:async';

import 'package:flutter/services.dart';
import 'package:nlu/nlu.dart' show SystemTarget;

enum LockResult { done, needsAdmin, failed }

/// Flashlight, system panels and screen lock.
abstract interface class SystemControls {
  Future<bool> flashlight({required bool on});

  /// Android does not let apps switch Wi-Fi, Bluetooth, the hotspot or mobile data: opens the
  /// settings. With [canAutomate], the accessibility helper switches it to [on].
  Future<bool> openPanel(SystemTarget target, {bool on = true});

  /// After [openPanel] with [canAutomate]: true once the helper has flipped the switch,
  /// false when it could not (the settings page stays open for the user).
  Future<bool> awaitAutomation();

  /// The accessibility helper (full build) is on: it does the last tap itself
  /// (Wi-Fi/Bluetooth switch, Telegram "send", the first YouTube video).
  Future<bool> canAutomate();

  /// Opens the system accessibility list, where the helper is turned on.
  Future<bool> openAutomationSettings();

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
  Future<bool> openPanel(SystemTarget target, {bool on = true}) async =>
      await _call<bool>('openPanel', {'kind': target.name, 'on': on}) ?? false;

  @override
  Future<bool> awaitAutomation() async {
    try {
      return await _call<bool>('awaitAutomation')
              .timeout(const Duration(seconds: 20)) ??
          false;
    } on TimeoutException {
      return false;
    }
  }

  @override
  Future<bool> canAutomate() async =>
      await _call<bool>('automationEnabled') ?? false;

  @override
  Future<bool> openAutomationSettings() async =>
      await _call<bool>('openAutomationSettings') ?? false;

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

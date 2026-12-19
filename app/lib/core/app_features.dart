import 'package:flutter/services.dart';

/// What this build can do. The Google Play build has no automatic SMS and no screen lock
/// (Play does not allow SEND_SMS or the device-admin API for this kind of app).
/// A laptop (Windows, Linux) has no calls, SMS, contacts, notifications to read, flashlight,
/// alarm clock or mobile data ([phone] is false).
class AppFeatures {
  const AppFeatures({
    this.autoSms = true,
    this.lockScreen = true,
    this.phone = true,
  });

  final bool autoSms;
  final bool lockScreen;

  /// Phone-only commands work (calls, SMS, Telegram chats, reading notifications, flashlight,
  /// alarm, mobile data, closing all apps).
  final bool phone;

  static const full = AppFeatures();
  static const desktop = AppFeatures(autoSms: false, phone: false);

  static Future<AppFeatures> load({bool desktop = false}) async {
    if (desktop) {
      return AppFeatures.desktop;
    }
    try {
      final m = await const MethodChannel('uz.yordamchi/background')
          .invokeMapMethod<String, Object?>('features');
      return AppFeatures(
        autoSms: m?['autoSms'] != false,
        lockScreen: m?['lockScreen'] != false,
      );
    } on Object {
      return full; // no platform channel (tests): behave like the full build
    }
  }
}

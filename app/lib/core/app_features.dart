import 'package:flutter/services.dart';

/// What this build can do. The Google Play build has no automatic SMS and no screen lock
/// (Play does not allow SEND_SMS or the device-admin API for this kind of app).
class AppFeatures {
  const AppFeatures({this.autoSms = true, this.lockScreen = true});

  final bool autoSms;
  final bool lockScreen;

  static const full = AppFeatures();

  static Future<AppFeatures> load() async {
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

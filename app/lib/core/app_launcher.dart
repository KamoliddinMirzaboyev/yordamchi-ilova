import 'package:flutter/services.dart';
import 'package:nlu/nlu.dart' show AppInfo;

/// Lists and starts installed apps and opens the camera. No permission is needed for any of it.
abstract interface class AppLauncher {
  /// Apps that have a launcher icon.
  Future<List<AppInfo>> installedApps();

  /// Starts the app; false when it could not be started.
  Future<bool> open(String packageName);

  /// Opens the camera ready for a photo (or a video). The user presses the shutter.
  Future<bool> openCamera({required bool video});
}

class MethodChannelAppLauncher implements AppLauncher {
  static const _channel = MethodChannel('uz.yordamchi/background');

  @override
  Future<List<AppInfo>> installedApps() async {
    try {
      final raw = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'listApps',
      );
      return [
        for (final m in raw ?? const <Map<Object?, Object?>>[])
          AppInfo(label: '${m['label']}', packageName: '${m['package']}'),
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<bool> open(String packageName) =>
      _bool('openApp', {'package': packageName});

  @override
  Future<bool> openCamera({required bool video}) =>
      _bool('openCamera', {'video': video});

  Future<bool> _bool(String method, Map<String, Object?> args) async {
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

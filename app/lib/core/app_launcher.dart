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

  /// Sets an alarm in the clock app (no screen is shown).
  Future<bool> setAlarm(int hour, int minute);

  /// Opens YouTube's search results for [query].
  Future<bool> searchVideo(String query);

  /// Opens the Telegram chat with [number], the text typed in; the user presses send.
  Future<bool> openTelegramChat(String number, String text);

  /// Stops the other apps; returns how many were asked to stop.
  Future<int> closeAllApps();

  /// Laptop: quits the app [packageName] (as listed by [installedApps]). false when it was not
  /// running or cannot be closed (always false on the phone).
  Future<bool> closeApp(String packageName);

  /// A notification with [text] at [when] (the planner); survives a restart.
  Future<bool> scheduleReminder(DateTime when, String text);

  /// Silent mode on/off. 'silent', 'vibrate' (no Do-Not-Disturb access yet), 'normal' or 'failed'.
  Future<String> setSilentMode({required bool on});

  /// Opens the screen where this app is given Do-Not-Disturb access (needed for full silence).
  Future<bool> openPolicyAccess();

  /// The system screenshot (needs the accessibility helper). false when it cannot be taken.
  Future<bool> takeScreenshot();

  /// Opens [url] in the browser (Chrome when it is installed).
  Future<bool> openUrl(Uri url);

  /// Laptop: opens the folder the user named in the file manager. Returns its name, or null
  /// when no such folder was found (always null on the phone).
  Future<String?> openFolder(String name);
}

/// Google's results page for [query].
Uri webSearchUri(String query) =>
    Uri.https('www.google.com', '/search', {'q': query});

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

  @override
  Future<bool> setAlarm(int hour, int minute) =>
      _bool('setAlarm', {'hour': hour, 'minute': minute});

  @override
  Future<bool> searchVideo(String query) =>
      _bool('searchVideo', {'query': query});

  @override
  Future<bool> openTelegramChat(String number, String text) =>
      _bool('openTelegramChat', {'number': number, 'text': text});

  @override
  Future<bool> openUrl(Uri url) => _bool('openUrl', {'url': url.toString()});

  @override
  Future<String?> openFolder(String name) async => null;

  @override
  Future<bool> scheduleReminder(DateTime when, String text) => _bool(
    'scheduleReminder',
    {'at': when.millisecondsSinceEpoch, 'text': text},
  );

  @override
  Future<bool> takeScreenshot() => _bool('screenshot', {});

  @override
  Future<String> setSilentMode({required bool on}) async {
    try {
      return await _channel.invokeMethod<String>('setSilent', {'on': on}) ??
          'failed';
    } on PlatformException {
      return 'failed';
    } on MissingPluginException {
      return 'failed';
    }
  }

  @override
  Future<bool> openPolicyAccess() => _bool('openPolicyAccess', {});

  @override
  Future<bool> closeApp(String packageName) async => false;

  @override
  Future<int> closeAllApps() async {
    try {
      return await _channel.invokeMethod<int>('closeAllApps') ?? 0;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }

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

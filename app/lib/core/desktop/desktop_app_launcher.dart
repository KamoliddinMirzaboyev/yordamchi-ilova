import 'dart:convert';
import 'dart:io';

import 'package:nlu/nlu.dart' show AppInfo;

import '../app_launcher.dart';
import 'folder_finder.dart';
import 'command_runner.dart';

/// The YouTube results page for [query] (opened in the default browser).
Uri youtubeSearchUri(String query) =>
    Uri.https('www.youtube.com', '/results', {'search_query': query});

/// The Chrome profile folder used last ("Default", "Profile 1"), read from Chrome's
/// `Local State` file. Passing it with `--profile-directory` skips the "Who's using Chrome?"
/// picker: Chrome opens with the account the user picked the last time.
String? lastChromeProfile(String localStateJson) {
  try {
    final m = jsonDecode(localStateJson);
    if (m is! Map) return null;
    final profile = m['profile'];
    if (profile is! Map) return null;
    final last = profile['last_used'];
    if (last is String && last.isNotEmpty) return last;
    final cache = profile['info_cache'];
    return cache is Map && cache.containsKey('Default') ? 'Default' : null;
  } on FormatException {
    return null;
  }
}

String? _readProfile(String path) {
  try {
    final f = File(path);
    return f.existsSync() ? lastChromeProfile(f.readAsStringSync()) : null;
  } on FileSystemException {
    return null;
  }
}

/// Laptop apps. Alarms, Telegram chats by phone number and closing every app are phone-only:
/// the assistant says so before it gets here, and these return false / 0 just in case.
abstract class DesktopAppLauncher implements AppLauncher {
  DesktopAppLauncher(this.runner);

  final CommandRunner runner;

  /// The user's home folder (tests choose another one).
  String? home;

  String get _home =>
      home ??
      Platform.environment['HOME'] ??
      Platform.environment['USERPROFILE'] ??
      '';

  /// Starts the file manager on [path].
  Future<bool> openPath(String path);

  @override
  Future<String?> openFolder(String name) async {
    final match = FolderFinder(home: _home).find(name);
    if (match == null || !await openPath(match.path)) {
      return null;
    }
    return match.name;
  }

  @override
  Future<bool> setAlarm(int hour, int minute) async => false;

  @override
  Future<bool> openTelegramChat(String number, String text) async => false;

  @override
  Future<int> closeAllApps() async => 0;

  @override
  Future<bool> scheduleReminder(DateTime when, String text) async => false;

  @override
  Future<bool> takeScreenshot() async => false;

  @override
  Future<String> setSilentMode({required bool on}) async => 'failed';

  @override
  Future<bool> openPolicyAccess() async => false;
}

/// A `.desktop` file's [Desktop Entry] group, as far as the launcher needs it.
class DesktopEntry {
  const DesktopEntry({required this.id, required this.name, this.exec});

  /// The file name ("org.gnome.Nautilus.desktop"): what `gtk-launch` takes.
  final String id;
  final String name;
  final String? exec;

  /// Parses the file; null for entries that must not be listed (hidden, not an application,
  /// meant only for another desktop).
  static DesktopEntry? parse(String id, String text) {
    var inMain = false;
    final values = <String, String>{};
    for (final raw in const LineSplitter().convert(text)) {
      final line = raw.trim();
      if (line.startsWith('[')) {
        inMain = line == '[Desktop Entry]';
        continue;
      }
      if (!inMain || line.startsWith('#')) {
        continue;
      }
      final eq = line.indexOf('=');
      if (eq > 0) {
        values.putIfAbsent(
          line.substring(0, eq).trim(),
          () => line.substring(eq + 1).trim(),
        );
      }
    }
    if (values['Type'] != 'Application' ||
        values['NoDisplay'] == 'true' ||
        values['Hidden'] == 'true' ||
        (values['OnlyShowIn'] ?? '').isNotEmpty) {
      return null;
    }
    final name = values['Name[uz]'] ?? values['Name'];
    if (name == null || name.isEmpty) {
      return null;
    }
    return DesktopEntry(id: id, name: name, exec: values['Exec']);
  }

  /// The Exec line without the field codes (%f, %U...), split into a command and arguments.
  List<String> get command {
    final out = <String>[];
    final buf = StringBuffer();
    var quoted = false;
    var any = false;
    final s = exec ?? '';
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == '"') {
        quoted = !quoted;
        any = true;
      } else if (c == r'\' && quoted && i + 1 < s.length) {
        buf.write(s[++i]);
      } else if (c == ' ' && !quoted) {
        if (any || buf.isNotEmpty) out.add(buf.toString());
        buf.clear();
        any = false;
      } else {
        buf.write(c);
      }
    }
    if (any || buf.isNotEmpty) out.add(buf.toString());
    return [
      for (final a in out)
        if (!RegExp(r'^%[a-zA-Z]$').hasMatch(a)) a.replaceAll('%%', '%'),
    ];
  }
}

/// Lists the apps of the GNOME/KDE menu from the XDG `applications` folders (Flatpak and Snap
/// export theirs there too) and starts them with `gtk-launch`.
class LinuxAppLauncher extends DesktopAppLauncher {
  LinuxAppLauncher({
    CommandRunner runner = const ProcessCommandRunner(),
    this.directories,
  }) : super(runner);

  /// Where the `.desktop` files are; the XDG folders when null.
  final List<String>? directories;

  /// Chrome's settings folder (~/.config); tests point it elsewhere.
  String? configHome;

  /// Chrome builds and the folder under ~/.config holding their `Local State`.
  static const chromes = <String, String>{
    'google-chrome.desktop': 'google-chrome',
    'google-chrome-beta.desktop': 'google-chrome-beta',
    'chromium.desktop': 'chromium',
    'chromium-browser.desktop': 'chromium',
    'com.google.Chrome.desktop': 'google-chrome',
    'org.chromium.Chromium.desktop': 'chromium',
  };

  String get _configHome =>
      configHome ??
      Platform.environment['XDG_CONFIG_HOME'] ??
      '${Platform.environment['HOME'] ?? ''}/.config';

  /// Command that starts Chrome with the profile used last, or null without Chrome.
  Future<List<String>?> _chrome() async {
    if (_entries.isEmpty) {
      await installedApps();
    }
    for (final MapEntry(key: id, value: folder) in chromes.entries) {
      final cmd = _entries[id]?.command;
      if (cmd == null || cmd.isEmpty) continue;
      final profile = _readProfile('$_configHome/$folder/Local State');
      return [...cmd, if (profile != null) '--profile-directory=$profile'];
    }
    return null;
  }

  final Map<String, DesktopEntry> _entries = {};

  /// Same order as the XDG spec: the user's own entries win over the system ones.
  static List<String> defaultDirectories(Map<String, String> env) {
    final home = env['HOME'] ?? '';
    final dataHome = env['XDG_DATA_HOME'] ?? '$home/.local/share';
    final dataDirs = (env['XDG_DATA_DIRS'] ?? '').isEmpty
        ? '/usr/local/share:/usr/share'
        : env['XDG_DATA_DIRS']!;
    return [
      '$dataHome/applications',
      for (final d in dataDirs.split(':'))
        if (d.isNotEmpty) '$d/applications',
      '/var/lib/flatpak/exports/share/applications',
      '$home/.local/share/flatpak/exports/share/applications',
      '/var/lib/snapd/desktop/applications',
    ];
  }

  @override
  Future<List<AppInfo>> installedApps() async {
    _entries.clear();
    final dirs = directories ?? defaultDirectories(Platform.environment);
    for (final path in dirs) {
      final dir = Directory(path);
      if (!dir.existsSync()) continue;
      try {
        for (final f in dir.listSync(recursive: true, followLinks: true)) {
          if (f is! File || !f.path.endsWith('.desktop')) continue;
          // Sub-folders give "kde-app.desktop" style ids.
          final id = f.path.substring(dir.path.length + 1).replaceAll('/', '-');
          if (_entries.containsKey(id)) continue;
          try {
            final e = DesktopEntry.parse(id, f.readAsStringSync());
            if (e != null) _entries[id] = e;
          } on FileSystemException {
            // unreadable entry: skip it
          } on FormatException {
            // not UTF-8: skip it
          }
        }
      } on FileSystemException {
        // unreadable folder: skip it
      }
    }
    return [
      for (final e in _entries.values)
        AppInfo(label: e.name, packageName: e.id),
    ];
  }

  /// Names the running program may have: from the Exec line, the file id and the label.
  /// (`pkill -x` compares the 15-character process name.)
  List<String> processNames(String packageName) {
    final e = _entries[packageName];
    final names = <String>{};
    if (e != null) {
      final cmd = e.command
          .where((a) => !a.contains('=') && a != 'env')
          .toList();
      if (cmd.isNotEmpty) names.add(cmd.first.split('/').last);
      names.add(e.name);
    }
    final stem = packageName
        .replaceAll(RegExp(r'\.desktop$'), '')
        .split('.')
        .last;
    names.add(stem);
    if (chromes.containsKey(packageName)) names.add('chrome');
    return [
      for (final n in names)
        if (n.trim().isNotEmpty) n.length > 15 ? n.substring(0, 15) : n,
    ];
  }

  @override
  Future<bool> closeApp(String packageName) async {
    if (_entries.isEmpty) await installedApps();
    for (final name in processNames(packageName)) {
      // SIGTERM: the app saves and quits by itself. -i: "Telegram" runs as "telegram-desktop".
      if ((await runner.run('pkill', ['-xi', name])).ok) return true;
    }
    return false;
  }

  @override
  Future<bool> open(String packageName) async {
    if (chromes.containsKey(packageName)) {
      // Straight to the user's account, not the profile picker.
      final chrome = await _chrome();
      if (chrome != null &&
          await runner.launch(chrome.first, chrome.sublist(1))) {
        return true;
      }
    }
    final id = packageName.endsWith('.desktop')
        ? packageName.substring(0, packageName.length - 8)
        : packageName;
    if ((await runner.run('gtk-launch', [id])).ok) {
      return true;
    }
    final cmd = _entries[packageName]?.command ?? const [];
    if (cmd.isEmpty) {
      return false;
    }
    return runner.launch(cmd.first, cmd.sublist(1));
  }

  /// GNOME's Camera (Snapshot) or Cheese, whichever is installed.
  @override
  Future<bool> openCamera({required bool video}) async {
    if (_entries.isEmpty) {
      await installedApps();
    }
    const known = [
      'org.gnome.Snapshot.desktop',
      'org.gnome.Cheese.desktop',
      'cheese.desktop',
      'org.kde.kamoso.desktop',
      'guvcview.desktop',
    ];
    for (final id in known) {
      if (_entries.containsKey(id)) {
        return open(id);
      }
    }
    return false;
  }

  @override
  Future<bool> openPath(String path) => runner.launch('xdg-open', [path]);

  @override
  Future<bool> searchVideo(String query) => openUrl(youtubeSearchUri(query));

  /// In Chrome (with the last used profile) when installed, else the default browser.
  @override
  Future<bool> openUrl(Uri url) async {
    final chrome = await _chrome();
    if (chrome != null &&
        await runner.launch(chrome.first, [...chrome.sublist(1), '$url'])) {
      return true;
    }
    return runner.launch('xdg-open', ['$url']);
  }
}

/// Start menu apps from `Get-StartApps` (classic and Store apps alike); the Start Menu
/// shortcut folders when PowerShell cannot be used.
class WindowsAppLauncher extends DesktopAppLauncher {
  WindowsAppLauncher({
    CommandRunner runner = const ProcessCommandRunner(),
    Map<String, String>? environment,
  }) : _env = environment,
       super(runner);

  final Map<String, String>? _env;

  /// [AppInfo.packageName] prefix of a Start-menu AppID (opened through shell:AppsFolder).
  static const appIdPrefix = 'appid:';

  /// Parses `Get-StartApps | ConvertTo-Json` (one object or a list).
  static List<AppInfo> parseStartApps(String json) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json.trim().isEmpty ? '[]' : json);
    } on FormatException {
      return const [];
    }
    final list = decoded is List ? decoded : [decoded];
    return [
      for (final o in list)
        if (o is Map &&
            '${o['Name'] ?? ''}'.isNotEmpty &&
            '${o['AppID'] ?? ''}'.isNotEmpty)
          AppInfo(
            label: '${o['Name']}',
            packageName: '$appIdPrefix${o['AppID']}',
          ),
    ];
  }

  @override
  Future<List<AppInfo>> installedApps() async {
    final r = await runner.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      '[Console]::OutputEncoding = [Text.Encoding]::UTF8; '
          'Get-StartApps | Select-Object Name, AppID | ConvertTo-Json -Compress',
    ], timeout: const Duration(seconds: 20));
    if (r.ok) {
      final apps = parseStartApps(r.stdout);
      if (apps.isNotEmpty) return apps;
    }
    return _shortcuts();
  }

  List<AppInfo> _shortcuts() {
    final env = _env ?? Platform.environment;
    final roots = [
      if (env['ProgramData'] case final d?)
        '$d\\Microsoft\\Windows\\Start Menu\\Programs',
      if (env['APPDATA'] case final d?)
        '$d\\Microsoft\\Windows\\Start Menu\\Programs',
    ];
    final apps = <String, AppInfo>{};
    for (final root in roots) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      try {
        for (final f in dir.listSync(recursive: true)) {
          final lower = f.path.toLowerCase();
          if (f is! File ||
              !(lower.endsWith('.lnk') || lower.endsWith('.url'))) {
            continue;
          }
          final name = f.uri.pathSegments.last;
          final label = Uri.decodeComponent(
            name.substring(0, name.lastIndexOf('.')),
          );
          if (label.toLowerCase().contains('uninstall')) continue;
          apps.putIfAbsent(
            label.toLowerCase(),
            () => AppInfo(label: label, packageName: f.path),
          );
        }
      } on FileSystemException {
        // unreadable folder: skip it
      }
    }
    return apps.values.toList();
  }

  @override
  Future<bool> closeApp(String packageName) async {
    // The window is asked to close first (unsaved work gets its question); nothing is killed.
    final apps = await installedApps();
    final label = apps
        .where((a) => a.packageName == packageName)
        .map((a) => a.label)
        .firstOrNull;
    if (label == null) return false;
    final q = label.replaceAll("'", "''");
    final r = await runner.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      "\$p = Get-Process | Where-Object { \$_.MainWindowHandle -ne 0 -and "
          "(\$_.MainWindowTitle -like '*$q*' -or \$_.ProcessName -like '*$q*') }; "
          "if (-not \$p) { exit 1 }; \$p | ForEach-Object { \$_.CloseMainWindow() | Out-Null }",
    ], timeout: const Duration(seconds: 15));
    return r.ok;
  }

  @override
  Future<bool> open(String packageName) async {
    final target = packageName.startsWith(appIdPrefix)
        ? 'shell:AppsFolder\\${packageName.substring(appIdPrefix.length)}'
        : packageName;
    return runner.launch('explorer.exe', [target]);
  }

  @override
  Future<bool> openCamera({required bool video}) =>
      runner.launch('explorer.exe', ['microsoft.windows.camera:']);

  @override
  Future<bool> openPath(String path) => runner.launch('explorer.exe', [path]);

  @override
  Future<bool> searchVideo(String query) => openUrl(youtubeSearchUri(query));

  /// Chrome with the profile used last when it is installed; otherwise rundll32 hands the URL
  /// to the default browser (without cmd.exe mangling the "&").
  @override
  Future<bool> openUrl(Uri url) async {
    final env = _env ?? Platform.environment;
    for (final base in [
      env['ProgramFiles'],
      env['ProgramFiles(x86)'],
      env['LOCALAPPDATA'],
    ]) {
      if (base == null) continue;
      final exe = '$base\\Google\\Chrome\\Application\\chrome.exe';
      if (!File(exe).existsSync()) continue;
      final profile = env['LOCALAPPDATA'] == null
          ? null
          : _readProfile(
              '${env['LOCALAPPDATA']}\\Google\\Chrome\\User Data\\Local State',
            );
      return runner.launch(exe, [
        if (profile != null) '--profile-directory=$profile',
        '$url',
      ]);
    }
    return runner.launch('rundll32.exe', [
      'url.dll,FileProtocolHandler',
      '$url',
    ]);
  }
}

import 'dart:io';

import 'command_runner.dart';

/// Starts the assistant when the user logs in (hidden, in the tray: `--background`).
abstract interface class DesktopAutostart {
  Future<bool> isEnabled();
  Future<void> setEnabled(bool enabled);
}

class NoAutostart implements DesktopAutostart {
  const NoAutostart();

  @override
  Future<bool> isEnabled() async => false;

  @override
  Future<void> setEnabled(bool enabled) async {}
}

/// `~/.config/autostart/koma-asist.desktop` (the XDG autostart folder every desktop reads).
class LinuxAutostart implements DesktopAutostart {
  LinuxAutostart({String? configHome, String? executable})
    : _file = File(
        '${configHome ?? Platform.environment['XDG_CONFIG_HOME'] ?? '${Platform.environment['HOME']}/.config'}'
        '/autostart/koma-asist.desktop',
      ),
      _exe = executable ?? Platform.resolvedExecutable;

  final File _file;
  final String _exe;

  @override
  Future<bool> isEnabled() async => _file.existsSync();

  @override
  Future<void> setEnabled(bool enabled) async {
    if (!enabled) {
      if (_file.existsSync()) _file.deleteSync();
      return;
    }
    _file.parent.createSync(recursive: true);
    final dir = File(_exe).parent.path;
    _file.writeAsStringSync(
      '[Desktop Entry]\n'
      'Type=Application\n'
      'Name=Koma Asist\n'
      'Comment=Offline Uzbek voice assistant (Hey Jimi)\n'
      'Exec="$_exe" --background\n'
      '${File('$dir/icon.png').existsSync() ? 'Icon=$dir/icon.png\n' : ''}'
      'Terminal=false\n'
      'Categories=Utility;\n',
    );
  }
}

/// `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` (no administrator rights needed).
class WindowsAutostart implements DesktopAutostart {
  WindowsAutostart({
    this.runner = const ProcessCommandRunner(),
    String? executable,
  }) : _exe = executable ?? Platform.resolvedExecutable;

  static const _key = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  final CommandRunner runner;
  final String _exe;

  @override
  Future<bool> isEnabled() async =>
      (await runner.run('reg', ['query', _key, '/v', 'KomaAsist'])).ok;

  @override
  Future<void> setEnabled(bool enabled) async {
    if (enabled) {
      await runner.run('reg', [
        'add',
        _key,
        '/v',
        'KomaAsist',
        '/t',
        'REG_SZ',
        '/d',
        '"$_exe" --background',
        '/f',
      ]);
    } else {
      await runner.run('reg', ['delete', _key, '/v', 'KomaAsist', '/f']);
    }
  }
}

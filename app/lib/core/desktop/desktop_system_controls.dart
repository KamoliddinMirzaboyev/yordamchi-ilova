import 'package:nlu/nlu.dart' show SystemTarget;

import '../system_controls.dart';
import 'command_runner.dart';

/// Laptop controls. Unlike Android, a desktop app may switch Wi-Fi and Bluetooth itself, so
/// [openPanel] really switches the radio and [awaitAutomation] reports whether it worked:
/// the assistant then says "Wi-Fi yoqildi" exactly as when the phone's helper did the tap.
abstract class DesktopSystemControls implements SystemControls {
  DesktopSystemControls(this.runner);

  final CommandRunner runner;
  bool _lastSwitch = false;

  /// Switches [target]; true when the system confirmed it.
  Future<bool> switchRadio(SystemTarget target, {required bool on});

  /// Laptops have no flashlight.
  @override
  Future<bool> flashlight({required bool on}) async => false;

  /// Returns false (nothing was done) for mobile data and the flashlight, which a laptop lacks.
  @override
  Future<bool> openPanel(SystemTarget target, {bool on = true}) async {
    if (target == SystemTarget.mobileData ||
        target == SystemTarget.flashlight) {
      _lastSwitch = false;
      return false;
    }
    _lastSwitch = await switchRadio(target, on: on);
    return _lastSwitch;
  }

  @override
  Future<bool> awaitAutomation() async => _lastSwitch;

  /// The switch is flipped by the app itself: nothing to turn on.
  @override
  Future<bool> canAutomate() async => true;

  @override
  Future<bool> openAutomationSettings() async => false;

  /// No device-admin step on a laptop: locking is always allowed.
  @override
  Future<bool> isAdminActive() async => true;

  @override
  Future<bool> requestAdmin() async => true;
}

/// Ubuntu and other Linux desktops: NetworkManager (`nmcli`), `rfkill`/`bluetoothctl`, logind.
class LinuxSystemControls extends DesktopSystemControls {
  LinuxSystemControls([super.runner = const ProcessCommandRunner()]);

  /// NetworkManager's name for the connection `nmcli dev wifi hotspot` creates.
  static const hotspotConnection = 'Hotspot';

  @override
  Future<bool> switchRadio(SystemTarget target, {required bool on}) async {
    switch (target) {
      case SystemTarget.wifi:
        return (await runner.run('nmcli', [
          'radio',
          'wifi',
          if (on) 'on' else 'off',
        ])).ok;
      case SystemTarget.bluetooth:
        return on ? _bluetoothOn() : _bluetoothOff();
      case SystemTarget.hotspot:
        if (!on) {
          return (await runner.run('nmcli', [
            'connection',
            'down',
            hotspotConnection,
          ])).ok;
        }
        // The hotspot needs the Wi-Fi radio; NetworkManager picks the name and password.
        await runner.run('nmcli', ['radio', 'wifi', 'on']);
        return (await runner.run('nmcli', [
          'device',
          'wifi',
          'hotspot',
        ], timeout: const Duration(seconds: 30))).ok;
      case SystemTarget.mobileData || SystemTarget.flashlight:
        return false;
    }
  }

  /// A soft-blocked adapter must be unblocked before BlueZ can power it.
  Future<bool> _bluetoothOn() async {
    final unblocked = (await runner.run('rfkill', ['unblock', 'bluetooth'])).ok;
    final power = await runner.run('bluetoothctl', ['power', 'on']);
    return _bluezSucceeded(power) || (unblocked && power.exitCode < 0);
  }

  Future<bool> _bluetoothOff() async {
    final power = await runner.run('bluetoothctl', ['power', 'off']);
    if (_bluezSucceeded(power)) {
      return true;
    }
    return (await runner.run('rfkill', ['block', 'bluetooth'])).ok;
  }

  /// Older bluetoothctl versions exit with 0 even on failure: read what it said.
  static bool _bluezSucceeded(CommandResult r) =>
      r.ok &&
      !r.stdout.contains('Failed') &&
      !r.stdout.contains('No default controller');

  @override
  Future<LockResult> lock() async {
    // logind first (GNOME, KDE, most desktops); then the screensaver helpers.
    const attempts = [
      ['loginctl', 'lock-session'],
      ['xdg-screensaver', 'lock'],
      [
        'dbus-send',
        '--session',
        '--dest=org.gnome.ScreenSaver',
        '--type=method_call',
        '/org/gnome/ScreenSaver',
        'org.gnome.ScreenSaver.Lock',
      ],
    ];
    for (final cmd in attempts) {
      if ((await runner.run(cmd.first, cmd.sublist(1))).ok) {
        return LockResult.done;
      }
    }
    return LockResult.failed;
  }
}

/// Windows 10/11: the WinRT Radio and tethering APIs, called from Windows PowerShell 5.1
/// (which can load WinRT types; PowerShell 7 cannot). `netsh` is the Wi-Fi fallback.
class WindowsSystemControls extends DesktopSystemControls {
  WindowsSystemControls([super.runner = const ProcessCommandRunner()]);

  /// Turns a WinRT IAsyncOperation into a result inside PowerShell.
  static const _await = r'''
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
  $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($op, $type) {
  $t = $asTask.MakeGenericMethod($type).Invoke($null, @($op))
  $t.Wait(-1) | Out-Null
  $t.Result
}
''';

  /// Sets the radio of [kind] ("WiFi" or "Bluetooth"); prints "Allowed" on success.
  static String radioScript(String kind, {required bool on}) =>
      '''
$_await
[Windows.Devices.Radios.Radio,Windows.System.Devices,ContentType=WindowsRuntime] | Out-Null
\$access = Await ([Windows.Devices.Radios.Radio]::RequestAccessAsync()) ([Windows.Devices.Radios.RadioAccessStatus])
\$radios = Await ([Windows.Devices.Radios.Radio]::GetRadiosAsync()) ([System.Collections.Generic.IReadOnlyList[Windows.Devices.Radios.Radio]])
\$radio = \$radios | Where-Object { \$_.Kind -eq '$kind' } | Select-Object -First 1
if (\$null -eq \$radio) { Write-Output 'NoRadio'; exit 1 }
\$result = Await (\$radio.SetStateAsync('${on ? 'On' : 'Off'}')) ([Windows.Devices.Radios.RadioAccessStatus])
Write-Output \$result
''';

  /// The Mobile hotspot switch (Settings > Network > Mobile hotspot); prints "Success".
  static String hotspotScript({required bool on}) =>
      '''
$_await
\$profile = [Windows.Networking.Connectivity.NetworkInformation,Windows.Networking.Connectivity,ContentType=WindowsRuntime]::GetInternetConnectionProfile()
if (\$null -eq \$profile) { Write-Output 'NoInternet'; exit 1 }
\$manager = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime]::CreateFromConnectionProfile(\$profile)
\$result = Await (\$manager.${on ? 'StartTetheringAsync' : 'StopTetheringAsync'}()) ([Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult])
Write-Output \$result.Status
''';

  Future<CommandResult> _powershell(String script) =>
      runner.run('powershell.exe', [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-Command',
        script,
      ], timeout: const Duration(seconds: 30));

  @override
  Future<bool> switchRadio(SystemTarget target, {required bool on}) async {
    switch (target) {
      case SystemTarget.wifi:
        final r = await _powershell(radioScript('WiFi', on: on));
        if (r.ok && r.stdout.contains('Allowed')) {
          return true;
        }
        // Older systems: switch the adapter itself (works when the app runs as administrator).
        return (await runner.run('netsh', [
          'interface',
          'set',
          'interface',
          'name=Wi-Fi',
          'admin=${on ? 'enabled' : 'disabled'}',
        ])).ok;
      case SystemTarget.bluetooth:
        final r = await _powershell(radioScript('Bluetooth', on: on));
        return r.ok && r.stdout.contains('Allowed');
      case SystemTarget.hotspot:
        final r = await _powershell(hotspotScript(on: on));
        return r.ok && r.stdout.contains('Success');
      case SystemTarget.mobileData || SystemTarget.flashlight:
        return false;
    }
  }

  @override
  Future<LockResult> lock() async {
    final r = await runner.run('rundll32.exe', ['user32.dll,LockWorkStation']);
    return r.ok ? LockResult.done : LockResult.failed;
  }
}

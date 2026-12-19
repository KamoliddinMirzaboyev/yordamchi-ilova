import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/app_launcher.dart' show webSearchUri;
import 'package:yordamchi/core/desktop/command_runner.dart';
import 'package:yordamchi/core/speech_text.dart';
import 'package:yordamchi/core/desktop/desktop_app_launcher.dart';
import 'package:yordamchi/core/desktop/desktop_audio.dart';
import 'package:yordamchi/core/desktop/folder_finder.dart';
import 'package:yordamchi/core/desktop/desktop_stubs.dart';
import 'package:yordamchi/core/desktop/desktop_system_controls.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/system_controls.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';
import 'package:yordamchi/features/assistant/intent_labels.dart';
import 'package:yordamchi/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;

import 'fakes.dart';

/// Records every command instead of running it; [results] answers by program name.
class FakeRunner implements CommandRunner {
  final List<List<String>> ran = [];
  final List<List<String>> launched = [];
  final Map<String, CommandResult> results = {};
  bool launchResult = true;

  @override
  Future<CommandResult> run(
    String executable,
    List<String> arguments, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    ran.add([executable, ...arguments]);
    return results[executable] ?? const CommandResult(0);
  }

  @override
  Future<bool> launch(String executable, List<String> arguments) async {
    launched.add([executable, ...arguments]);
    return launchResult;
  }
}

void main() {
  closeAppTests();
  late FakeRunner runner;
  setUp(() => runner = FakeRunner());

  group('LinuxSystemControls', () {
    test('Wi-Fi is switched with nmcli and reported as done', () async {
      final c = LinuxSystemControls(runner);
      expect(await c.canAutomate(), isTrue);
      expect(await c.openPanel(SystemTarget.wifi, on: true), isTrue);
      expect(await c.awaitAutomation(), isTrue);
      expect(await c.openPanel(SystemTarget.wifi, on: false), isTrue);
      expect(runner.ran, [
        ['nmcli', 'radio', 'wifi', 'on'],
        ['nmcli', 'radio', 'wifi', 'off'],
      ]);
    });

    test('a failing nmcli is not reported as done', () async {
      runner.results['nmcli'] = const CommandResult(8, '', 'Error');
      final c = LinuxSystemControls(runner);
      expect(await c.openPanel(SystemTarget.wifi), isFalse);
      expect(await c.awaitAutomation(), isFalse);
    });

    test('Bluetooth on unblocks rfkill, then powers the adapter', () async {
      runner.results['bluetoothctl'] = const CommandResult(
        0,
        'Changing power on succeeded',
      );
      final c = LinuxSystemControls(runner);
      expect(await c.openPanel(SystemTarget.bluetooth, on: true), isTrue);
      expect(runner.ran, [
        ['rfkill', 'unblock', 'bluetooth'],
        ['bluetoothctl', 'power', 'on'],
      ]);
    });

    test('bluetoothctl saying "Failed" with exit 0 is a failure', () async {
      runner.results['bluetoothctl'] = const CommandResult(
        0,
        'Failed to set power on: org.bluez.Error.Failed',
      );
      runner.results['rfkill'] = const CommandResult(1);
      final c = LinuxSystemControls(runner);
      expect(await c.openPanel(SystemTarget.bluetooth, on: true), isFalse);
    });

    test('Bluetooth off falls back to rfkill block', () async {
      runner.results['bluetoothctl'] = CommandResult.missing;
      final c = LinuxSystemControls(runner);
      expect(await c.openPanel(SystemTarget.bluetooth, on: false), isTrue);
      expect(runner.ran.last, ['rfkill', 'block', 'bluetooth']);
    });

    test(
      'hotspot uses nmcli device wifi hotspot and connection down',
      () async {
        final c = LinuxSystemControls(runner);
        await c.openPanel(SystemTarget.hotspot, on: true);
        await c.openPanel(SystemTarget.hotspot, on: false);
        expect(runner.ran, [
          ['nmcli', 'radio', 'wifi', 'on'],
          ['nmcli', 'device', 'wifi', 'hotspot'],
          ['nmcli', 'connection', 'down', 'Hotspot'],
        ]);
      },
    );

    test('mobile data and the flashlight do nothing on a laptop', () async {
      final c = LinuxSystemControls(runner);
      expect(await c.openPanel(SystemTarget.mobileData), isFalse);
      expect(await c.flashlight(on: true), isFalse);
      expect(runner.ran, isEmpty);
    });

    test('lock uses loginctl, then the screensaver helpers', () async {
      final c = LinuxSystemControls(runner);
      expect(await c.lock(), LockResult.done);
      expect(runner.ran, [
        ['loginctl', 'lock-session'],
      ]);
      runner
        ..ran.clear()
        ..results['loginctl'] = const CommandResult(1);
      expect(await c.lock(), LockResult.done);
      expect(runner.ran.map((c) => c.first), ['loginctl', 'xdg-screensaver']);
      runner
        ..results['xdg-screensaver'] = CommandResult.missing
        ..results['dbus-send'] = const CommandResult(1);
      expect(await c.lock(), LockResult.failed);
    });
  });

  group('WindowsSystemControls', () {
    test('Wi-Fi goes through the WinRT Radio API', () async {
      runner.results['powershell.exe'] = const CommandResult(0, 'Allowed\r\n');
      final c = WindowsSystemControls(runner);
      expect(await c.openPanel(SystemTarget.wifi, on: true), isTrue);
      expect(await c.awaitAutomation(), isTrue);
      final cmd = runner.ran.single;
      expect(cmd.first, 'powershell.exe');
      expect(cmd.last, contains("Kind -eq 'WiFi'"));
      expect(cmd.last, contains("SetStateAsync('On')"));
    });

    test('when WinRT refuses Wi-Fi, netsh is tried', () async {
      runner.results['powershell.exe'] = const CommandResult(
        0,
        'DeniedBySystem',
      );
      final c = WindowsSystemControls(runner);
      expect(await c.openPanel(SystemTarget.wifi, on: false), isTrue);
      expect(runner.ran.last, [
        'netsh',
        'interface',
        'set',
        'interface',
        'name=Wi-Fi',
        'admin=disabled',
      ]);
    });

    test('Bluetooth off', () async {
      runner.results['powershell.exe'] = const CommandResult(0, 'Allowed');
      final c = WindowsSystemControls(runner);
      expect(await c.openPanel(SystemTarget.bluetooth, on: false), isTrue);
      expect(runner.ran.single.last, contains("Kind -eq 'Bluetooth'"));
      expect(runner.ran.single.last, contains("SetStateAsync('Off')"));
    });

    test('the mobile hotspot uses the tethering manager', () async {
      runner.results['powershell.exe'] = const CommandResult(0, 'Success');
      final c = WindowsSystemControls(runner);
      expect(await c.openPanel(SystemTarget.hotspot, on: true), isTrue);
      expect(runner.ran.single.last, contains('StartTetheringAsync'));
      runner.results['powershell.exe'] = const CommandResult(
        0,
        'WiFiDeviceOff',
      );
      expect(await c.openPanel(SystemTarget.hotspot, on: false), isFalse);
    });

    test('lock calls LockWorkStation', () async {
      final c = WindowsSystemControls(runner);
      expect(await c.lock(), LockResult.done);
      expect(runner.ran.single, ['rundll32.exe', 'user32.dll,LockWorkStation']);
    });
  });

  group('Linux apps', () {
    test('a .desktop entry is parsed, hidden ones are skipped', () {
      final e = DesktopEntry.parse('org.telegram.desktop.desktop', '''
[Desktop Entry]
Type=Application
Name=Telegram Desktop
Exec="/opt/Telegram/Telegram" -- %u
[Desktop Action quit]
Name=Quit
''')!;
      expect(e.name, 'Telegram Desktop');
      expect(e.command, ['/opt/Telegram/Telegram', '--']);
      expect(
        DesktopEntry.parse(
          'x.desktop',
          '[Desktop Entry]\nType=Application\nName=X\nNoDisplay=true',
        ),
        isNull,
      );
      expect(
        DesktopEntry.parse('y.desktop', '[Desktop Entry]\nType=Link\nName=Y'),
        isNull,
      );
      expect(
        DesktopEntry.parse(
          'z.desktop',
          '[Desktop Entry]\nType=Application\nName=Files\nName[uz]=Fayllar',
        )!.name,
        'Fayllar',
      );
    });

    test(
      'apps are listed from the folders and opened with gtk-launch',
      () async {
        final tmp = Directory.systemTemp.createTempSync('apps');
        addTearDown(() => tmp.deleteSync(recursive: true));
        File('${tmp.path}/firefox.desktop').writeAsStringSync(
          '[Desktop Entry]\nType=Application\nName=Firefox\nExec=firefox %u\n',
        );
        File('${tmp.path}/hidden.desktop').writeAsStringSync(
          '[Desktop Entry]\nType=Application\nName=Hidden\nNoDisplay=true\n',
        );
        final launcher = LinuxAppLauncher(
          runner: runner,
          directories: [tmp.path],
        );
        final apps = await launcher.installedApps();
        expect(apps.map((a) => a.label), ['Firefox']);
        expect(
          AppResolver(apps).resolve('firefoksni')?.app.packageName,
          'firefox.desktop',
        );
        expect(await launcher.open('firefox.desktop'), isTrue);
        expect(runner.ran.single, ['gtk-launch', 'firefox']);

        // Without gtk-launch the Exec line is run.
        runner.results['gtk-launch'] = CommandResult.missing;
        expect(await launcher.open('firefox.desktop'), isTrue);
        expect(runner.launched.single, ['firefox']);
      },
    );

    test('YouTube search opens the browser with the words encoded', () async {
      final launcher = LinuxAppLauncher(runner: runner, directories: const []);
      expect(await launcher.searchVideo("Sherali Jo'rayev"), isTrue);
      expect(runner.launched.single, [
        'xdg-open',
        "https://www.youtube.com/results?search_query=Sherali+Jo%27rayev",
      ]);
    });

    test('phone-only launcher calls do nothing', () async {
      final launcher = LinuxAppLauncher(runner: runner, directories: const []);
      expect(await launcher.setAlarm(6, 0), isFalse);
      expect(await launcher.openTelegramChat('+998', 'salom'), isFalse);
      expect(await launcher.closeAllApps(), 0);
      expect(await launcher.openCamera(video: false), isFalse);
      expect(runner.ran, isEmpty);
    });
  });

  group('Chrome', () {
    test('the last used profile is read from Local State', () {
      expect(
        lastChromeProfile(
          '{"profile":{"last_used":"Profile 1","info_cache":{"Default":{}}}}',
        ),
        'Profile 1',
      );
      expect(
        lastChromeProfile('{"profile":{"info_cache":{"Default":{}}}}'),
        'Default',
      );
      expect(lastChromeProfile('broken'), isNull);
    });

    test(
      'Chrome and web pages open with the user\'s profile, not the picker',
      () async {
        final tmp = Directory.systemTemp.createTempSync('chrome');
        addTearDown(() => tmp.deleteSync(recursive: true));
        Directory('${tmp.path}/apps').createSync();
        File('${tmp.path}/apps/google-chrome.desktop').writeAsStringSync(
          '[Desktop Entry]\nType=Application\nName=Google Chrome\n'
          'Exec=/usr/bin/google-chrome-stable %U\n',
        );
        Directory('${tmp.path}/google-chrome').createSync();
        File('${tmp.path}/google-chrome/Local State')
            .writeAsStringSync('{"profile":{"last_used":"Default"}}');
        final launcher = LinuxAppLauncher(
          runner: runner,
          directories: ['${tmp.path}/apps'],
        )..configHome = tmp.path;
        await launcher.installedApps();
        expect(await launcher.open('google-chrome.desktop'), isTrue);
        expect(runner.launched.last, [
          '/usr/bin/google-chrome-stable',
          '--profile-directory=Default',
        ]);
        expect(runner.ran, isEmpty); // no gtk-launch: it would show the picker
        await launcher.openUrl(Uri.parse('https://kun.uz'));
        expect(runner.launched.last, [
          '/usr/bin/google-chrome-stable',
          '--profile-directory=Default',
          'https://kun.uz',
        ]);
      },
    );

    test('without Chrome the default browser opens the page', () async {
      final launcher = LinuxAppLauncher(runner: runner, directories: const []);
      await launcher.openUrl(webSearchUri('ob havo'));
      expect(runner.launched.single, [
        'xdg-open',
        'https://www.google.com/search?q=ob+havo',
      ]);
    });
  });

  group('folders', () {
    late Directory home;
    setUp(() {
      home = Directory.systemTemp.createTempSync('home');
      addTearDown(() => home.deleteSync(recursive: true));
      for (final d in [
        'Desktop/Loyihalar/Yordamchi',
        'Downloads',
        'Documents',
        '.cache/Loyihalar',
      ]) {
        Directory('${home.path}/$d').createSync(recursive: true);
      }
    });

    test('standard folders by their Uzbek or English name', () {
      final f = FolderFinder(home: home.path);
      expect(f.find('desktop')?.path, '${home.path}/Desktop');
      expect(f.find('yuklamalar')?.name, 'Downloads');
      expect(f.find('hujjatlar')?.name, 'Documents');
    });

    test('any folder below home, spoken loosely; hidden ones are skipped', () {
      final f = FolderFinder(home: home.path);
      expect(f.find('loyihalar')?.path, '${home.path}/Desktop/Loyihalar');
      expect(f.find('loyihalr')?.name, 'Loyihalar');
      expect(f.find('yordamchi')?.name, 'Yordamchi');
      expect(f.find('qwertyuiop'), isNull);
    });

    test('"Loyihalar papkasini och" opens it in the file manager', () async {
      final launcher = LinuxAppLauncher(runner: runner, directories: const [])
        ..home = home.path;
      expect(await launcher.openFolder('loyihalar'), 'Loyihalar');
      expect(runner.launched.single, [
        'xdg-open',
        '${home.path}/Desktop/Loyihalar',
      ]);
      expect(await launcher.openFolder('yo\'q papka'), isNull);
    });
  });

  group('Windows apps', () {
    test('Get-StartApps output is parsed (one app or many)', () {
      expect(
        WindowsAppLauncher.parseStartApps(
          '[{"Name":"Telegram","AppID":"Telegram.TelegramDesktop"},{"Name":"","AppID":"x"}]',
        ).map((a) => (a.label, a.packageName)),
        [('Telegram', 'appid:Telegram.TelegramDesktop')],
      );
      expect(
        WindowsAppLauncher.parseStartApps(
          '{"Name":"Paint","AppID":"Microsoft.Paint_8wekyb3d8bbwe!App"}',
        ).single.label,
        'Paint',
      );
      expect(WindowsAppLauncher.parseStartApps('not json'), isEmpty);
    });

    test(
      'apps open through shell:AppsFolder; videos through the browser',
      () async {
        runner.results['powershell.exe'] = const CommandResult(
          0,
          '[{"Name":"Calculator","AppID":"Microsoft.WindowsCalculator_8wekyb3d8bbwe!App"}]',
        );
        final launcher = WindowsAppLauncher(
          runner: runner,
          environment: const {},
        );
        final apps = await launcher.installedApps();
        expect(apps.single.label, 'Calculator');
        expect(await launcher.open(apps.single.packageName), isTrue);
        expect(runner.launched.last, [
          'explorer.exe',
          r'shell:AppsFolder\Microsoft.WindowsCalculator_8wekyb3d8bbwe!App',
        ]);
        await launcher.searchVideo('yangi qo‘shiq');
        expect(runner.launched.last.first, 'rundll32.exe');
        expect(
          runner.launched.last.last,
          startsWith('https://www.youtube.com/results?search_query='),
        );
      },
    );
  });

  test('desktop permissions: only the microphone', () async {
    const g = DesktopPermissionsGateway();
    expect(await g.status(AppPermission.microphone), PermissionState.granted);
    expect(await g.request(AppPermission.contacts), PermissionState.denied);
  });

  test('desktop bridge ticks while "running"', () async {
    final bridge = DesktopBackgroundBridge(
      tickEvery: const Duration(milliseconds: 5),
    );
    addTearDown(bridge.dispose);
    var ticks = 0;
    final sub = bridge.ticks.listen((_) => ticks++);
    addTearDown(sub.cancel);
    expect(await bridge.isRunning(), isFalse);
    expect(await bridge.startService(), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(ticks, greaterThan(0));
    await bridge.stopService();
    expect(await bridge.isRunning(), isFalse);
  });

  test('wav header for the Windows player', () {
    final wav = wavBytes(Uint8List(100), 22050);
    final b = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(b.getUint32(24, Endian.little), 22050);
    expect(b.getUint32(40, Endian.little), 100);
    expect(wav.length, 144);
  });

  group('assistant on a Linux laptop', () {
    late FakeRecognizer recognizer;
    late FakeVoice voice;
    final l10n = lookupAppLocalizations(const Locale('uz'));

    Future<ProviderContainer> start() async {
      recognizer = FakeRecognizer();
      voice = FakeVoice();
      final c = ProviderContainer(
        overrides: [
          hostPlatformProvider.overrideWithValue(HostPlatform.linux),
          recognizerProvider.overrideWithValue(recognizer),
          audioSourceProvider.overrideWithValue(FakeAudio()),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          voiceProvider.overrideWithValue(voice),
          systemControlsProvider.overrideWithValue(LinuxSystemControls(runner)),
          appLauncherProvider.overrideWithValue(
            LinuxAppLauncher(runner: runner, directories: const []),
          ),
        ],
      );
      addTearDown(c.dispose);
      c.listen(assistantControllerProvider, (_, _) {});
      await pumpEventQueue();
      return c;
    }

    Future<CallPrompt?> say(ProviderContainer c, String text) async {
      await c.read(assistantControllerProvider.notifier).toggle();
      await pumpEventQueue();
      recognizer.emit(text, isFinal: true, endOfTurn: true);
      await pumpEventQueue();
      return c.read(assistantControllerProvider).callPrompt;
    }

    test('"Wifini yoq" switches it and says "Wi-Fi yoqildi"', () async {
      final c = await start();
      final p = await say(c, 'Wifini yoq');
      expect(runner.ran, [
        ['nmcli', 'radio', 'wifi', 'on'],
      ]);
      expect(p?.kind, CallPromptKind.panelOpened);
      expect(callPromptText(l10n, p!), 'Wi-Fi yoqildi.');
      expect(voice.spoken.last, contains('Wi-Fi yoqildi'));
    });

    test('"Bluetoothni o\'chir" and a refused switch', () async {
      runner.results['bluetoothctl'] = const CommandResult(
        1,
        'No default controller available',
      );
      runner.results['rfkill'] = const CommandResult(1);
      final c = await start();
      final p = await say(c, "Bluetoothni o'chir");
      expect(p?.kind, CallPromptKind.switchFailed);
    });

    test('phone-only commands explain themselves and never crash', () async {
      final c = await start();
      for (final text in [
        'Onamga qo\'ng\'iroq qil',
        'Fonarni yoq',
        'Oxirgi smsni o\'qi',
        'Barcha ilovalarni yop',
      ]) {
        final p = await say(c, text);
        expect(p?.kind, CallPromptKind.phoneOnly, reason: text);
        expect(callPromptText(l10n, p!), contains('faqat telefonda'));
      }
      expect(runner.ran, isEmpty);
    });

    test('sites and searches open in the browser', () async {
      final c = await start();
      var p = await say(c, 'kun.uz ni och');
      expect(p?.kind, CallPromptKind.websiteOpened);
      expect(runner.launched.last, ['xdg-open', 'https://kun.uz']);
      expect(callPromptText(l10n, p!), 'kun.uz ochildi.');
      p = await say(c, 'Гуглда об-ҳаво қидир');
      expect(p?.kind, CallPromptKind.webSearchOpened);
      expect(
        runner.launched.last.last,
        'https://www.google.com/search?q=ob+havo',
      );
    });

    test(
      'a folder named by voice is opened, an unknown one is reported',
      () async {
        final tmp = Directory.systemTemp.createTempSync('home2');
        addTearDown(() => tmp.deleteSync(recursive: true));
        Directory('${tmp.path}/Loyihalar').createSync();
        final c = await start();
        c.read(appLauncherProvider).runtimeType; // the Linux launcher
        (c.read(appLauncherProvider) as LinuxAppLauncher).home = tmp.path;
        var p = await say(c, 'Loyihalar papkasini och');
        expect(p?.kind, CallPromptKind.folderOpened);
        expect(callPromptText(l10n, p!), contains('Loyihalar'));
        p = await say(c, 'Zzzxqv papkasini och');
        expect(p?.kind, CallPromptKind.folderNotFound);
      },
    );

    test('lock, time and YouTube work', () async {
      final c = await start();
      expect((await say(c, 'Ekranni qulfla'))?.kind, CallPromptKind.locked);
      expect(runner.ran.single, ['loginctl', 'lock-session']);
      expect((await say(c, 'Soat necha'))?.kind, CallPromptKind.timeIs);
      final p = await say(c, "YouTube'dan Sherali Jo'rayevni qo'yib ber");
      expect(p?.kind, CallPromptKind.videoOpened);
      expect(runner.launched.single.first, 'xdg-open');
    });
  });
}

void closeAppTests() {
  test('English names are respelled for the voice', () {
    expect(prepareSpeech('Bluetooth yoqildi'), 'Blutuz yoqildi');
    expect(prepareSpeech('Wi-Fi ni yoqdim'), 'Vay fay ni yoqdim');
    expect(prepareSpeech('Bluetoothni'), 'Blutuzni');
  });
  test('closing an app signals its process by name', () async {
    final tmp = Directory.systemTemp.createTempSync('apps');
    addTearDown(() => tmp.deleteSync(recursive: true));
    File('${tmp.path}/telegram.desktop').writeAsStringSync(
      '[Desktop Entry]\nType=Application\nName=Telegram\nExec=telegram-desktop -- %u\n',
    );
    final runner = FakeRunner();
    final l = LinuxAppLauncher(runner: runner, directories: [tmp.path]);
    expect(await l.closeApp('telegram.desktop'), isTrue);
    expect(runner.ran.first, ['pkill', '-xi', 'telegram-deskto']);
    runner.results['pkill'] = const CommandResult(1);
    expect(await l.closeApp('telegram.desktop'), isFalse);
  });
  test('"telegramni va fayllarni yop" parses as closeApp', () {
    final i = IntentParser().parse('telegramni va fayllarni yop');
    expect(i.type, IntentType.closeApp);
    expect(i.appQuery, 'telegramni va fayllarni');
    expect(
      IntentParser().parse('google chrome ni yop').appQuery,
      'google chrome',
    );
  });
}

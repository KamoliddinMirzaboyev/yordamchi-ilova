import 'dart:async';
import 'dart:typed_data';

import 'package:asr/asr.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/alias_store.dart';
import 'package:yordamchi/core/background_bridge.dart';
import 'package:yordamchi/core/contacts_repository.dart';
import 'package:yordamchi/core/app_launcher.dart';
import 'package:voice/voice.dart';
import 'package:yordamchi/core/dialer.dart';
import 'package:yordamchi/core/online_info.dart';
import 'package:yordamchi/core/message_reader.dart';
import 'package:yordamchi/core/sms_sender.dart';
import 'package:yordamchi/core/system_controls.dart';
import 'package:yordamchi/core/audio_source.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/settings_store.dart';

class FakeRecognizer implements SpeechRecognizer {
  FakeRecognizer({this.initError});

  Object? initError;
  int initCalls = 0;
  int startCalls = 0;
  final List<String?> startedWith = [];
  int finishCalls = 0;
  final List<Float32List> pushed = [];
  StreamController<AsrResult>? _controller;

  @override
  Future<void> init() async {
    initCalls++;
    final error = initError;
    if (error != null) throw error;
  }

  @override
  Stream<AsrResult> start({String? language}) {
    startCalls++;
    startedWith.add(language);
    return (_controller = StreamController<AsrResult>()).stream;
  }

  void emit(String text, {bool isFinal = false, bool endOfTurn = false}) {
    _controller!.add(
      AsrResult(
        text: text,
        isFinal: isFinal,
        endOfTurn: endOfTurn,
        at: Duration.zero,
      ),
    );
  }

  @override
  void pushAudio(Float32List pcm) => pushed.add(pcm);

  @override
  Future<void> finish() async {
    finishCalls++;
    final c = _controller;
    if (c != null && !c.isClosed) {
      // close() only completes once someone listens; do not wait for it.
      unawaited(c.close());
    }
  }

  @override
  Future<void> dispose() async {}
}

class FakeAudio implements AudioSource {
  StreamController<Float32List>? _controller;
  int startCalls = 0;
  int stopCalls = 0;
  Object? startError;

  void emit(Float32List chunk) => _controller!.add(chunk);

  @override
  Future<Stream<Float32List>> start() async {
    startCalls++;
    final error = startError;
    if (error != null) throw error;
    return (_controller = StreamController<Float32List>()).stream;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {}
}

class FakePermissions implements PermissionsGateway {
  FakePermissions({this.current = PermissionState.granted, this.afterRequest});

  /// Same answer for every permission; enough for these tests.
  PermissionState current;

  /// What the system dialog returns; null = unchanged.
  PermissionState? afterRequest;

  /// Permissions whose answer never changes (even after a request).
  final Map<AppPermission, PermissionState> fixed = {};
  final List<AppPermission> asked = [];
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<PermissionState> status(AppPermission permission) async =>
      fixed[permission] ?? current;

  @override
  Future<PermissionState> request(AppPermission permission) async {
    requests++;
    asked.add(permission);
    final pinned = fixed[permission];
    if (pinned != null) {
      return pinned;
    }
    return current = afterRequest ?? current;
  }

  @override
  Future<void> openSettings() async {
    settingsOpened++;
  }
}

class FakeContactsRepository implements ContactsRepository {
  FakeContactsRepository(this.contacts, {this.error});

  List<Contact> contacts;
  Object? error;
  int loads = 0;

  @override
  Future<List<Contact>> loadAll() async {
    loads++;
    final e = error;
    if (e != null) {
      throw e;
    }
    return contacts;
  }
}

class MemoryAliasStore implements AliasStore {
  MemoryAliasStore([List<Alias>? initial]) : saved = [...?initial];

  List<Alias> saved;
  int saves = 0;

  @override
  Future<List<Alias>> load() async => [...saved];

  @override
  Future<void> save(List<Alias> aliases) async {
    saves++;
    saved = [...aliases];
  }
}

class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this.current = const AppSettings()]);

  AppSettings current;
  int saves = 0;

  @override
  Future<AppSettings> load() async => current;

  @override
  Future<void> save(AppSettings settings) async {
    saves++;
    current = settings;
  }
}

class FakeBridge implements BackgroundBridge {
  final _triggers = StreamController<String>.broadcast();
  final _dismissals = StreamController<void>.broadcast();

  /// The user tapped outside the card.
  void dismiss() => _dismissals.add(null);

  final _ticks = StreamController<void>.broadcast();
  final _stopPressed = StreamController<void>.broadcast();

  /// The service's heartbeat.
  void tick() => _ticks.add(null);
  void pressStop() => _stopPressed.add(null);

  @override
  Stream<void> get ticks => _ticks.stream;

  @override
  Stream<void> get stopPressed => _stopPressed.stream;

  @override
  Stream<void> get dismissals => _dismissals.stream;
  int starts = 0;
  int stops = 0;
  bool startResult = true;
  final List<({String title, String text})> statuses = [];
  int batteryOpened = 0;
  final List<({String status, String text, OverlayMode mode})> overlays = [];
  final List<double> levels = [];
  int overlayHides = 0;
  bool overlayAllowed = true;
  int overlaySettingsOpened = 0;

  void trigger([String source = 'notification']) => _triggers.add(source);

  @override
  Stream<String> get triggers => _triggers.stream;

  @override
  Future<bool> startService() async {
    starts++;
    return startResult;
  }

  @override
  Future<void> stopService() async {
    stops++;
  }

  @override
  Future<bool> isRunning() async => starts > stops;

  @override
  Future<void> updateStatus({
    required String title,
    required String text,
  }) async {
    statuses.add((title: title, text: text));
  }

  @override
  Future<void> openBatterySettings() async {
    batteryOpened++;
  }

  bool ignoringBattery = false;
  int batteryRequests = 0;

  @override
  Future<bool> isIgnoringBattery() async => ignoringBattery;

  @override
  Future<void> requestIgnoreBattery() async => batteryRequests++;

  @override
  Future<bool> canShowOverlay() async => overlayAllowed;

  @override
  Future<void> openOverlaySettings() async {
    overlaySettingsOpened++;
  }

  @override
  Future<void> overlayShow({
    required String status,
    required String text,
    required OverlayMode mode,
  }) async {
    overlays.add((status: status, text: text, mode: mode));
  }

  @override
  Future<void> overlayLevel(double level) async {
    levels.add(level);
  }

  int screenWakes = 0;

  @override
  Future<void> wakeScreen() async {
    screenWakes++;
  }

  bool otherRecording = false;
  List<double>? location;

  @override
  Future<List<double>?> lastLocation() async => location;

  @override
  Future<bool> otherAppRecording() async => otherRecording;

  @override
  Future<void> overlayHide() async {
    overlayHides++;
  }
}

class FakeAppLauncher implements AppLauncher {
  FakeAppLauncher([this.apps = const []]);

  List<AppInfo> apps;
  final List<String> opened = [];
  final List<bool> cameras = [];
  bool result = true;

  @override
  Future<List<AppInfo>> installedApps() async => apps;

  @override
  Future<bool> open(String packageName) async {
    opened.add(packageName);
    return result;
  }

  @override
  Future<bool> openCamera({required bool video}) async {
    cameras.add(video);
    return result;
  }

  final List<(int, int)> alarms = [];
  final List<String> videos = [];
  final List<(String, String)> telegrams = [];
  int closed = 0;

  @override
  Future<bool> setAlarm(int hour, int minute) async {
    alarms.add((hour, minute));
    return result;
  }

  @override
  Future<bool> searchVideo(String query) async {
    videos.add(query);
    return result;
  }

  @override
  Future<bool> openTelegramChat(String number, String text) async {
    telegrams.add((number, text));
    return result;
  }

  final List<Uri> urls = [];

  @override
  Future<bool> openUrl(Uri url) async {
    urls.add(url);
    return result;
  }

  final List<String> folders = [];
  String? folderResult = 'Desktop';

  @override
  Future<String?> openFolder(String name) async {
    folders.add(name);
    return folderResult;
  }

  final reminders = <(DateTime, String)>[];
  int screenshots = 0;
  final silentCalls = <bool>[];
  String silentResult = 'silent';
  int policyOpened = 0;

  @override
  Future<String> setSilentMode({required bool on}) async {
    silentCalls.add(on);
    return silentResult;
  }

  @override
  Future<bool> openPolicyAccess() async {
    policyOpened++;
    return true;
  }

  @override
  Future<bool> scheduleReminder(DateTime when, String text) async {
    reminders.add((when, text));
    return result;
  }

  @override
  Future<bool> takeScreenshot() async {
    screenshots++;
    return result;
  }

  final closedApps = <String>[];

  @override
  Future<bool> closeApp(String packageName) async {
    closedApps.add(packageName);
    return true;
  }

  @override
  Future<int> closeAllApps() async {
    closed++;
    return 7;
  }
}

class FakeSystemControls implements SystemControls {
  final List<bool> flashes = [];
  final List<SystemTarget> panels = [];
  LockResult lockResult = LockResult.done;
  int locks = 0;
  int adminRequests = 0;
  bool ok = true;

  @override
  Future<bool> flashlight({required bool on}) async {
    flashes.add(on);
    return ok;
  }

  final List<bool> panelStates = [];
  bool automate = false;
  int automationOpened = 0;

  @override
  Future<bool> openPanel(SystemTarget target, {bool on = true}) async {
    panels.add(target);
    panelStates.add(on);
    return ok;
  }

  @override
  Future<bool> canAutomate() async => automate;

  /// What the accessibility helper reports after a switch.
  bool automationDone = true;

  @override
  Future<bool> awaitAutomation() async => automationDone;

  @override
  Future<bool> openAutomationSettings() async {
    automationOpened++;
    return true;
  }

  @override
  Future<LockResult> lock() async {
    locks++;
    return lockResult;
  }

  bool adminActive = true;

  @override
  Future<bool> isAdminActive() async => adminActive;

  @override
  Future<bool> requestAdmin() async {
    adminRequests++;
    return true;
  }
}

class FakeMessageReader implements MessageReader {
  FakeMessageReader([this.messages = const []]);

  List<IncomingMessage> messages;
  bool enabled = true;
  int settingsOpened = 0;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<List<IncomingMessage>> recent() async => messages;
}

class FakeVoice implements VoiceResponder {
  final List<String> spoken = [];

  @override
  double speed = 1;

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}

  @override
  Future<void> warmUp(Iterable<String> phrases) async {}
}

class FakeSmsSender implements SmsSender {
  final List<(String, String)> sent = [];
  bool result = true;

  final List<(String, String)> composed = [];

  @override
  Future<bool> compose(String number, String text) async {
    composed.add((number, text));
    return result;
  }

  @override
  Future<bool> send(String number, String text) async {
    sent.add((number, text));
    return result;
  }
}

class FakeDialer implements Dialer {
  final List<String> calls = [];
  bool result = true;

  @override
  Future<bool> call(String number) async {
    calls.add(number);
    return result;
  }
}

class FakeOnlineInfo implements OnlineInfo {
  bool offline = false;
  WeatherInfo weatherNow = const WeatherInfo(
    temp: -2,
    min: -6,
    max: 3,
    code: 61,
    rainChance: 70,
    windKmh: 12,
  );
  final rates = <String, double>{'USD': 12150.0, 'EUR': 13300.0, 'UZS': 1.0};
  City? askedCity;
  int? askedDay;

  @override
  Future<WeatherInfo?> weather(City city, int dayOffset) async {
    askedCity = city;
    askedDay = dayOffset;
    return offline ? null : weatherNow;
  }

  @override
  Future<double?> rateToUzs(String code) async => offline ? null : rates[code];
}

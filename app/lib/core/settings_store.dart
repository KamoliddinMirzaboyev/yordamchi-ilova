import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Language codes inside the TinyASR Uzbek model (see TinyAsrRecognizer.language).
const asrLanguages = <String>['uz-Cyrl', 'uz-Latn', 'uz-Latin-Russian'];

/// Default name that wakes the assistant ("Hey Jimi").
const defaultWakeName = 'Jimi';

/// User preferences. Everything here is stored on the device only.
class AppSettings {
  const AppSettings({
    this.asrLanguage = 'uz-Cyrl',
    this.autoStopOnEndOfTurn = true,
    this.showDebugInfo = true,
    this.backgroundEnabled = false,
    this.wakeEnabled = true,
    this.wakeName = defaultWakeName,
    this.voiceEnabled = true,
    this.onboardingDone = false,
    this.voiceSpeed = 1.0,
    this.introDone = false,
    this.grantPending = false,
    this.cityId = 'toshkent',
    this.useLocation = true,
    this.lat,
    this.lon,
  });

  /// One of [asrLanguages].
  final String asrLanguage;

  /// Stop listening by itself when the engine decides the sentence is over.
  final bool autoStopOnEndOfTurn;

  /// Show confidence and latency under the recognized command.
  final bool showDebugInfo;

  /// Keep the assistant running (foreground service) when the app screen is closed.
  final bool backgroundEnabled;

  /// While [backgroundEnabled], listen for "Hey [wakeName]" and start a command by voice.
  final bool wakeEnabled;

  /// The first-run permission screen was completed (or skipped).
  final bool onboardingDone;

  /// Region for the weather and the prayer times (an id of nlu's [cities]).
  final String cityId;

  /// Weather and prayer times by the phone's position (the last one seen is kept in [lat], [lon]).
  final bool useLocation;
  final double? lat;
  final double? lon;

  /// "Grant all" was started and not finished (the app may have been restarted by Android).
  final bool grantPending;

  /// The first-run tour was seen.
  final bool introDone;

  /// Speaking speed of the voice (0.8 slow .. 1.3 fast).
  final double voiceSpeed;

  /// Speak the answers aloud (offline Uzbek voice).
  final bool voiceEnabled;

  /// The name after "Hey" (one word).
  final String wakeName;

  AppSettings copyWith({
    String? asrLanguage,
    bool? autoStopOnEndOfTurn,
    bool? showDebugInfo,
    bool? backgroundEnabled,
    bool? wakeEnabled,
    String? wakeName,
    bool? voiceEnabled,
    bool? onboardingDone,
    double? voiceSpeed,
    bool? introDone,
    bool? grantPending,
    String? cityId,
    bool? useLocation,
    double? lat,
    double? lon,
  }) => AppSettings(
    asrLanguage: asrLanguage ?? this.asrLanguage,
    autoStopOnEndOfTurn: autoStopOnEndOfTurn ?? this.autoStopOnEndOfTurn,
    showDebugInfo: showDebugInfo ?? this.showDebugInfo,
    backgroundEnabled: backgroundEnabled ?? this.backgroundEnabled,
    wakeEnabled: wakeEnabled ?? this.wakeEnabled,
    wakeName: wakeName ?? this.wakeName,
    voiceEnabled: voiceEnabled ?? this.voiceEnabled,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    voiceSpeed: voiceSpeed ?? this.voiceSpeed,
    introDone: introDone ?? this.introDone,
    grantPending: grantPending ?? this.grantPending,
    cityId: cityId ?? this.cityId,
    useLocation: useLocation ?? this.useLocation,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
  );

  Map<String, Object> toJson() => {
    'useLocation': useLocation,
    if (lat != null) 'lat': lat!,
    if (lon != null) 'lon': lon!,
    'asrLanguage': asrLanguage,
    'autoStopOnEndOfTurn': autoStopOnEndOfTurn,
    'showDebugInfo': showDebugInfo,
    'backgroundEnabled': backgroundEnabled,
    'wakeEnabled': wakeEnabled,
    'wakeName': wakeName,
    'voiceEnabled': voiceEnabled,
    'onboardingDone': onboardingDone,
    'voiceSpeed': voiceSpeed,
    'introDone': introDone,
    'grantPending': grantPending,
    'cityId': cityId,
  };

  /// Tolerant: a missing, wrong-typed or unknown value falls back to the default.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const defaults = AppSettings();
    bool flag(String key, bool fallback) =>
        json[key] is bool ? json[key] as bool : fallback;
    final language = json['asrLanguage'];
    final name = json['wakeName'];
    return AppSettings(
      asrLanguage: language is String && asrLanguages.contains(language)
          ? language
          : defaults.asrLanguage,
      autoStopOnEndOfTurn: flag(
        'autoStopOnEndOfTurn',
        defaults.autoStopOnEndOfTurn,
      ),
      showDebugInfo: flag('showDebugInfo', defaults.showDebugInfo),
      backgroundEnabled: flag('backgroundEnabled', defaults.backgroundEnabled),
      wakeEnabled: flag('wakeEnabled', defaults.wakeEnabled),
      voiceEnabled: flag('voiceEnabled', defaults.voiceEnabled),
      onboardingDone: flag('onboardingDone', defaults.onboardingDone),
      introDone: flag('introDone', defaults.introDone),
      grantPending: flag('grantPending', defaults.grantPending),
      useLocation: flag('useLocation', defaults.useLocation),
      lat: json['lat'] is num ? (json['lat'] as num).toDouble() : null,
      lon: json['lon'] is num ? (json['lon'] as num).toDouble() : null,
      cityId: json['cityId'] is String
          ? json['cityId'] as String
          : defaults.cityId,
      voiceSpeed: json['voiceSpeed'] is num
          ? (json['voiceSpeed'] as num).toDouble().clamp(0.7, 1.4)
          : defaults.voiceSpeed,
      wakeName: name is String && isValidWakeName(name)
          ? name.trim()
          : defaults.wakeName,
    );
  }

  /// One word, 3..20 letters: a longer phrase is too easy to trigger by accident or to miss.
  static bool isValidWakeName(String name) {
    final t = name.trim();
    return t.length >= 3 && t.length <= 20 && !t.contains(RegExp(r'\s'));
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.asrLanguage == asrLanguage &&
      other.autoStopOnEndOfTurn == autoStopOnEndOfTurn &&
      other.showDebugInfo == showDebugInfo &&
      other.backgroundEnabled == backgroundEnabled &&
      other.wakeEnabled == wakeEnabled &&
      other.wakeName == wakeName &&
      other.voiceEnabled == voiceEnabled &&
      other.onboardingDone == onboardingDone &&
      other.voiceSpeed == voiceSpeed &&
      other.introDone == introDone &&
      other.grantPending == grantPending &&
      other.cityId == cityId &&
      other.useLocation == useLocation &&
      other.lat == lat &&
      other.lon == lon;

  @override
  int get hashCode => Object.hash(
    asrLanguage,
    autoStopOnEndOfTurn,
    showDebugInfo,
    backgroundEnabled,
    wakeEnabled,
    wakeName,
    voiceEnabled,
    onboardingDone,
    voiceSpeed,
    introDone,
    grantPending,
    cityId,
    useLocation,
    lat,
    lon,
  );
}

abstract interface class SettingsStore {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

class SharedPrefsSettingsStore implements SettingsStore {
  static const _key = 'settings_v1';

  /// A fresh install listens for the wake word from the start (the app is meant to be always on).
  static const firstRun = AppSettings(backgroundEnabled: true);

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      return firstRun;
    }
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return firstRun;
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(settings.toJson()));
  }
}

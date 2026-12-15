import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Language codes inside the TinyASR Uzbek model (see TinyAsrRecognizer.language).
const asrLanguages = <String>['uz-Cyrl', 'uz-Latn', 'uz-Latin-Russian'];

/// User preferences. Everything here is stored on the device only.
class AppSettings {
  const AppSettings({
    this.asrLanguage = 'uz-Cyrl',
    this.autoStopOnEndOfTurn = true,
    this.showDebugInfo = true,
  });

  /// One of [asrLanguages].
  final String asrLanguage;

  /// Stop listening by itself when the engine decides the sentence is over.
  final bool autoStopOnEndOfTurn;

  /// Show confidence and latency under the recognized command.
  final bool showDebugInfo;

  AppSettings copyWith({
    String? asrLanguage,
    bool? autoStopOnEndOfTurn,
    bool? showDebugInfo,
  }) => AppSettings(
    asrLanguage: asrLanguage ?? this.asrLanguage,
    autoStopOnEndOfTurn: autoStopOnEndOfTurn ?? this.autoStopOnEndOfTurn,
    showDebugInfo: showDebugInfo ?? this.showDebugInfo,
  );

  Map<String, Object> toJson() => {
    'asrLanguage': asrLanguage,
    'autoStopOnEndOfTurn': autoStopOnEndOfTurn,
    'showDebugInfo': showDebugInfo,
  };

  /// Tolerant: a missing, wrong-typed or unknown value falls back to the default.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const defaults = AppSettings();
    final language = json['asrLanguage'];
    return AppSettings(
      asrLanguage: language is String && asrLanguages.contains(language)
          ? language
          : defaults.asrLanguage,
      autoStopOnEndOfTurn: json['autoStopOnEndOfTurn'] is bool
          ? json['autoStopOnEndOfTurn'] as bool
          : defaults.autoStopOnEndOfTurn,
      showDebugInfo: json['showDebugInfo'] is bool
          ? json['showDebugInfo'] as bool
          : defaults.showDebugInfo,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.asrLanguage == asrLanguage &&
      other.autoStopOnEndOfTurn == autoStopOnEndOfTurn &&
      other.showDebugInfo == showDebugInfo;

  @override
  int get hashCode =>
      Object.hash(asrLanguage, autoStopOnEndOfTurn, showDebugInfo);
}

abstract interface class SettingsStore {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

class SharedPrefsSettingsStore implements SettingsStore {
  static const _key = 'settings_v1';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      return const AppSettings();
    }
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(settings.toJson()));
  }
}

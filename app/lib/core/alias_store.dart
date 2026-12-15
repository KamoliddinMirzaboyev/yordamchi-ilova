import 'dart:convert';

import 'package:nlu/nlu.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's nicknames ("akam" -> contact). Local only.
abstract interface class AliasStore {
  Future<List<Alias>> load();
  Future<void> save(List<Alias> aliases);
}

class SharedPrefsAliasStore implements AliasStore {
  static const _key = 'aliases_v1';

  @override
  Future<List<Alias>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      return [];
    }
    try {
      return [
        for (final e in jsonDecode(raw) as List<dynamic>)
          Alias(
            (e as Map<String, dynamic>)['alias'] as String,
            e['contactId'] as String,
          ),
      ];
    } on Object {
      // A corrupted value must never crash the app; start with no aliases.
      return [];
    }
  }

  @override
  Future<void> save(List<Alias> aliases) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode([
        for (final a in aliases) {'alias': a.alias, 'contactId': a.contactId},
      ]),
    );
  }
}

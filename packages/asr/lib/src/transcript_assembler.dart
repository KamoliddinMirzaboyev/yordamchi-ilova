import 'dart:convert';

import 'speech_recognizer.dart';

/// Turns TinyASR's JSON events into [AsrResult]s. Pure Dart, no native code.
///
/// Events (include/tinyasr.h): `commit` = final words, appended; `replace` = all
/// committed words rewritten; `partial` = not-final words (`open` then `tail`),
/// replacing the previous partial; `eou` = end-of-turn probability at a pause.
class TranscriptAssembler {
  final List<_Word> _committed = [];
  List<_Word> _partial = [];

  /// Probability above which an `eou` event ends the utterance (per the header: > 0.5).
  static const eouThreshold = 0.5;

  String get text => _join([..._committed, ..._partial]);

  /// Applies one JSON array of events and returns the updates to publish.
  List<AsrResult> apply(String json, Duration at, {bool finishing = false}) {
    final results = <AsrResult>[];
    final events = json.isEmpty
        ? const <dynamic>[]
        : jsonDecode(json) as List<dynamic>;
    var changed = false;
    for (final e in events) {
      final event = e as Map<String, dynamic>;
      switch (event['type']) {
        case 'commit':
          _committed.addAll(_words(event['words']));
          _partial = [];
          changed = true;
        case 'replace':
          _committed
            ..clear()
            ..addAll(_words(event['words']));
          _partial = [];
          changed = true;
        case 'partial':
          _partial = [..._words(event['open']), ..._words(event['tail'])];
          changed = true;
        case 'eou':
          final p = (event['p'] as num).toDouble();
          if (p > eouThreshold) {
            if (changed) {
              results.add(AsrResult(text: text, isFinal: false, at: at));
              changed = false;
            }
            results.add(
              AsrResult(text: text, isFinal: true, endOfTurn: true, at: at),
            );
          }
      }
    }
    if (changed) results.add(AsrResult(text: text, isFinal: finishing, at: at));
    return results;
  }

  static List<_Word> _words(Object? raw) => [
    for (final w in (raw as List<dynamic>? ?? const []))
      _Word(
        (w as Map<String, dynamic>)['text'] as String,
        (w['join'] as bool?) ?? false,
      ),
  ];

  static String _join(List<_Word> words) {
    final b = StringBuffer();
    for (final w in words) {
      if (b.isNotEmpty && !w.join) b.write(' ');
      b.write(w.text);
    }
    return b.toString().trim();
  }
}

class _Word {
  const _Word(this.text, this.join);
  final String text;
  final bool join;
}

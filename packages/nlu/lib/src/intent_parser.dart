import 'intent.dart';
import 'lexicon.dart';
import 'normalizer.dart';
import 'similarity.dart';
import 'suffix_stripper.dart';

/// Rule-based parser: Uzbek utterance -> [Intent]. Pure and deterministic.
///
/// Order matters: confirmations (whole utterance) -> send -> read -> call.
/// "Sending" comes before "calling" so that "akamga telefon olib kel deb yoz"
/// is a message, not a call.
class IntentParser {
  const IntentParser({this.stripper = const SuffixStripper()});

  final SuffixStripper stripper;

  Intent parse(String raw) {
    final text = normalize(raw);
    if (text.isEmpty) return const Intent(IntentType.unknown, confidence: 0);
    final tokens = text.split(' ');
    final folded = tokens.map(fold).toList();
    return _confirmation(text, folded) ??
        _choice(text, folded) ??
        _send(text, tokens, folded) ??
        _read(text, folded) ??
        _timeDate(text, folded) ??
        _lock(text, folded) ??
        _system(text, folded) ??
        _capture(text, folded) ??
        _openApp(text, tokens, folded) ??
        _call(text, tokens, folded) ??
        Intent(IntentType.unknown, confidence: 0, normalizedText: text);
  }

  // ---- confirmations -------------------------------------------------------

  static String _collapse(String s) =>
      s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);

  static final _yes = yesWords.map(_collapse).toSet();
  static final _noStrong = noStrongWords.map(_collapse).toSet();
  static final _noAll = noWeakWords.map(_collapse).toSet();
  static final _yesFillers = yesFillers.map(_collapse).toSet();

  Intent? _confirmation(String text, List<String> folded) {
    if (cancelPhrases.contains(folded.join(' '))) {
      return Intent(IntentType.cancel, normalizedText: text);
    }
    final c = folded.map(_collapse).toList();
    if (c.every((w) => _yes.contains(w) || _yesFillers.contains(w)) &&
        c.any(_yes.contains)) {
      return Intent(IntentType.confirmYes, normalizedText: text);
    }
    if (c.every(_noAll.contains) && c.any(_noStrong.contains)) {
      return Intent(IntentType.confirmNo, normalizedText: text);
    }
    return null;
  }

  // ---- choosing from a list ------------------------------------------------

  /// "ikkinchisi", "2", "uchinchisini tanla": one choice word plus optional fillers.
  Intent? _choice(String text, List<String> folded) {
    int? index;
    for (final w in folded) {
      final i = _choiceIndexOf(w);
      if (i != null && index == null) {
        index = i;
      } else if (!choiceFillers.contains(w)) {
        return null;
      }
    }
    if (index == null) {
      return null;
    }
    return Intent(IntentType.choose, choiceIndex: index, normalizedText: text);
  }

  static int? _choiceIndexOf(String word) {
    final exact = choiceStems[word];
    if (exact != null) {
      return exact;
    }
    for (final e in choiceStems.entries) {
      // Ordinals carry suffixes ("ikkinchisini"); plain numerals must match exactly.
      if (e.key.endsWith('chi') || e.key == 'oxirgi' || e.key == 'songgi') {
        if (word.startsWith(e.key)) {
          return e.value;
        }
      }
    }
    return null;
  }

  // ---- send message --------------------------------------------------------

  Intent? _send(String text, List<String> tokens, List<String> folded) {
    // Pattern A: "<contact> <text> deb [sms|xabar] yoz|jo'nat|yubor"
    for (var i = folded.length - 2; i >= 0; i--) {
      if (folded[i] != 'deb') {
        continue;
      }
      var j = i + 1;
      if (j < folded.length - 1 && messageNouns.contains(folded[j])) {
        j++;
      }
      if (sendVerbs.contains(folded[j])) {
        final (contact, body) = _splitContact(tokens.sublist(0, i));
        return _sendIntent(text, contact, body, 1);
      }
    }
    // Pattern B: "<contact> xabar yoz <text>"
    for (var i = 0; i < folded.length - 1; i++) {
      if (messageNouns.contains(folded[i]) &&
          sendVerbs.contains(folded[i + 1])) {
        final head = tokens.sublist(0, i);
        final tail = tokens.sublist(i + 2);
        if (head.isEmpty) {
          final (contact, body) = _splitContact(tail);
          return _sendIntent(text, contact, body, 0.9);
        }
        return _sendIntent(text, head.join(' '), tail, 0.9);
      }
    }
    return null;
  }

  Intent _sendIntent(
    String text,
    String? contact,
    List<String> body,
    double confidence,
  ) => Intent(
    IntentType.sendMessage,
    contactQuery: contact,
    messageText: body.isEmpty ? null : body.join(' '),
    confidence: confidence,
    normalizedText: text,
  );

  /// Splits "contact message..." into its two parts. The contact is the first word, or the first
  /// two when only the second carries -ga ("Sardor Karimovga ..."). Names with
  /// more words are not guessed: the resolver asks instead.
  (String?, List<String>) _splitContact(List<String> tokens) {
    if (tokens.isEmpty) return (null, const []);
    if (stripper.hasDative(tokens[0])) return (tokens[0], tokens.sublist(1));
    if (tokens.length >= 3 &&
        !stripper.isRelational(tokens[0]) &&
        stripper.hasDative(tokens[1])) {
      return ('${tokens[0]} ${tokens[1]}', tokens.sublist(2));
    }
    return (tokens[0], tokens.sublist(1));
  }

  // ---- read messages -------------------------------------------------------

  Intent? _read(String text, List<String> folded) {
    if (folded.any(readVerbs.contains)) {
      // What is left is the source: "telegramdan kelgan xabarni o'qi", "oxirgi sms ni o'qi".
      final source = <String>[
        for (final w in folded)
          if (!readVerbs.contains(w) && !readFillers.contains(w)) w,
      ];
      return Intent(
        IntentType.readMessages,
        appQuery: source.isEmpty ? null : source.join(' '),
        count: folded.any(readManyWords.contains) ? 3 : 1,
        normalizedText: text,
      );
    }
    return null;
  }

  // ---- time and date -------------------------------------------------------

  static bool _any(List<String> folded, Set<String> words) =>
      folded.any(words.contains);

  /// "Soat nechi bo'ldi?", "Hozir vaqt qancha?", "Bugun sana qaysi?", "Bugun qaysi kun?".
  Intent? _timeDate(String text, List<String> folded) {
    const asks = {
      'nechi',
      'nechchi',
      'necha',
      'nechada',
      'qancha',
      'qaysi',
      'qanday',
      'nima',
      'aytchi',
      'ayting',
      'ayt',
    };
    if (_any(folded, openVerbs)) {
      return null; // "soatni och" opens the clock app
    }
    final hasSoat = folded.any(
      (w) => w == 'soat' || w == 'soatni' || w == 'vaqt' || w == 'vaqtni',
    );
    if (hasSoat &&
        (_any(folded, asks) || folded.any((w) => w.startsWith('nech')))) {
      return Intent(IntentType.tellTime, normalizedText: text);
    }
    final hasDate = folded.any(
      (w) =>
          w == 'sana' ||
          w == 'sanani' ||
          w == 'kun' ||
          w == 'kuni' ||
          w == 'bugun' ||
          w == 'hafta' ||
          w == 'haftaning' ||
          w == 'oy' ||
          w == 'yil',
    );
    if (hasDate &&
        (_any(folded, asks) || folded.any((w) => w.startsWith('nech')))) {
      // "bugun nima qilaman" style sentences have no date word besides "bugun": need sana/kun.
      if (folded.any(
        (w) =>
            w == 'sana' ||
            w == 'sanani' ||
            w == 'kun' ||
            w == 'kuni' ||
            w == 'haftaning' ||
            w.startsWith('nechanchi') ||
            w == 'oy' ||
            w == 'yil',
      )) {
        return Intent(IntentType.tellDate, normalizedText: text);
      }
    }
    return null;
  }

  // ---- phone controls ------------------------------------------------------

  static bool _starts(String w, List<String> prefixes) =>
      prefixes.any((p) => w.startsWith(p));

  static bool? _direction(List<String> folded) {
    // Exact verb forms first: "ochir" must not be read from "ochgin" etc.
    if (folded.any((w) => _starts(w, offVerbPrefixes))) {
      return false;
    }
    if (folded.any((w) => w == 'yoq' || _starts(w, onVerbPrefixes))) {
      return true;
    }
    return null;
  }

  Intent? _lock(String text, List<String> folded) {
    if (folded.any((w) => _starts(w, lockStarts))) {
      return Intent(IntentType.lockScreen, normalizedText: text);
    }
    // "Ekranni o'chir" turns the screen off = lock it.
    if (folded.any((w) => w.startsWith('ekran')) &&
        _direction(folded) == false) {
      return Intent(IntentType.lockScreen, normalizedText: text);
    }
    return null;
  }

  Intent? _system(String text, List<String> folded) {
    SystemTarget? target;
    for (var i = 0; i < folded.length; i++) {
      final w = folded[i];
      if (_starts(w, wifiStarts) ||
          (w == 'wi' &&
              i + 1 < folded.length &&
              folded[i + 1].startsWith('fi'))) {
        target = SystemTarget.wifi;
      } else if (_starts(w, bluetoothStarts)) {
        target = SystemTarget.bluetooth;
      } else if (_starts(w, hotspotStarts) ||
          (w.startsWith('faol') &&
              folded.skip(i).any((x) => x.startsWith('nuqta')))) {
        target = SystemTarget.hotspot;
      } else if (_starts(w, flashlightStarts)) {
        target = SystemTarget.flashlight;
      }
    }
    final on = _direction(folded);
    if (target == null || on == null) {
      return null;
    }
    return Intent(
      IntentType.systemToggle,
      systemTarget: target,
      turnOn: on,
      normalizedText: text,
    );
  }

  // ---- camera and apps -----------------------------------------------------

  /// "rasmga ol", "video yoz": opens the camera in the right mode.
  Intent? _capture(String text, List<String> folded) {
    if (!folded.any(captureVerbs.contains)) {
      return null;
    }
    if (folded.any(videoNouns.contains)) {
      return Intent(IntentType.recordVideo, normalizedText: text);
    }
    if (folded.any(photoNouns.contains)) {
      return Intent(IntentType.takePhoto, normalizedText: text);
    }
    return null;
  }

  /// "APP och": the rest of the words (minus fillers) is the app name.
  Intent? _openApp(String text, List<String> tokens, List<String> folded) {
    final verbAt = <int>{};
    for (var i = 0; i < folded.length; i++) {
      if (openVerbs.contains(folded[i])) {
        verbAt.add(i);
      } else if (i + 1 < folded.length &&
          (startWordPairs[folded[i]]?.contains(folded[i + 1]) ?? false)) {
        verbAt
          ..add(i)
          ..add(i + 1);
      }
    }
    if (verbAt.isEmpty) {
      return null;
    }
    final name = <String>[
      for (var i = 0; i < tokens.length; i++)
        if (!verbAt.contains(i) && !openFillers.contains(folded[i])) tokens[i],
    ];
    return Intent(
      IntentType.openApp,
      appQuery: name.isEmpty ? null : name.join(' '),
      normalizedText: text,
    );
  }

  // ---- call ----------------------------------------------------------------

  /// Typos allowed per keyword: none for short words, one otherwise.
  static int _maxDistance(String keyword) => keyword.length <= 4 ? 0 : 1;

  /// Distance of [token] to the closest call noun within tolerance, or null.
  static int? _callNounDistance(String token) {
    int? best;
    for (final noun in callNouns) {
      final d = editDistance(token, noun);
      if (d <= _maxDistance(noun) && (best == null || d < best)) best = d;
    }
    return best;
  }

  Intent? _call(String text, List<String> tokens, List<String> folded) {
    var worst = -1; // largest typo distance among the keywords used
    final used = <int>{};
    for (var i = 0; i < folded.length; i++) {
      final d = _callNounDistance(folded[i]);
      if (d != null) {
        used.add(i);
        if (d > worst) worst = d;
      }
    }
    if (used.isEmpty) {
      for (var i = 0; i < folded.length; i++) {
        if (callVerbs.contains(folded[i])) {
          used.add(i);
          worst = 0;
        }
      }
    }
    if (used.isEmpty) {
      // "Anvar bilan gaplashmoqchiman"
      for (var i = 0; i < folded.length; i++) {
        if (talkVerbPrefixes.any(folded[i].startsWith)) {
          used.add(i);
          worst = 0;
          for (var j = 0; j < folded.length; j++) {
            if (folded[j] == 'bilan') {
              used.add(j);
            }
          }
        }
      }
    }
    if (used.isEmpty) return null;

    final contact = <String>[
      for (var i = 0; i < tokens.length; i++)
        if (!used.contains(i) && !callFillers.contains(folded[i])) tokens[i],
    ];
    return Intent(
      IntentType.call,
      contactQuery: contact.isEmpty ? null : contact.join(' '),
      confidence: 1 - 0.15 * worst,
      normalizedText: text,
    );
  }
}

/// The message text out of an utterance spoken while the assistant asks "what to write?":
/// "ketyapman" and "ketyapman deb yoz" both give "ketyapman". Apostrophes are kept.
String extractMessageBody(String raw) {
  final tokens = normalize(raw).split(' ').where((t) => t.isNotEmpty).toList();
  final folded = tokens.map(fold).toList();
  for (var i = folded.length - 1; i >= 0; i--) {
    if (folded[i] != 'deb') {
      continue;
    }
    var j = i + 1;
    if (j < folded.length && messageNouns.contains(folded[j])) {
      j++;
    }
    final tail = folded.sublist(j);
    if (tail.isEmpty || tail.every(sendVerbs.contains) && tail.length <= 2) {
      return tokens.sublist(0, i).join(' ');
    }
  }
  return tokens.join(' ');
}

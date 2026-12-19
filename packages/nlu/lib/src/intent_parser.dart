import 'intent.dart';
import 'lexicon.dart';
import 'normalizer.dart';
import 'prayer_times.dart' show Prayer;
import 'similarity.dart';
import 'spoken_number.dart';
import 'spoken_phone.dart';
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
        _alarm(text, folded) ??
        _reminder(text, tokens, folded) ??
        _closeApps(text, folded) ??
        _closeApp(text, tokens, folded) ??
        _currency(text, folded) ??
        _weather(text, folded) ??
        _prayer(text, folded) ??
        _folder(text, tokens, folded) ??
        _web(text, tokens, folded) ??
        _playVideo(text, tokens, folded) ??
        _read(text, folded) ??
        _timeDate(text, folded) ??
        _silent(text, folded) ??
        _screenshot(text, folded) ??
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
        final (app, head) = _channel(tokens.sublist(0, i));
        final (contact, body) = _splitContact(head);
        return _sendIntent(text, contact, body, 1, app);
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
    double confidence, [
    String? app,
  ]) => Intent(
    IntentType.sendMessage,
    messageApp: app,
    contactQuery: contact,
    messageText: body.isEmpty ? null : body.join(' '),
    confidence: confidence,
    normalizedText: text,
  );

  /// "Telegramda Inomjonga salom": drops the app word and says which app it was.
  (String?, List<String>) _channel(List<String> tokens) {
    for (var i = 0; i < tokens.length; i++) {
      final w = fold(tokens[i]);
      if (w.startsWith('telegram') || w.startsWith('telegrm')) {
        return (
          'telegram',
          [...tokens.sublist(0, i), ...tokens.sublist(i + 1)],
        );
      }
    }
    return (null, tokens);
  }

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

  // ---- alarm ---------------------------------------------------------------

  static const _alarmStarts = [
    'budilnik',
    'budilnk',
    'budilnig',
    'uygotkich',
    'uygotgich',
    'uygot',
    'butunlik',
    'budunlik',
    'budulnik',
    'budilnk',
    'alarm',
  ];

  /// "budilnik" and what the recognizer makes of it ("butunlik", "budilnek").
  static bool _isAlarmWord(String w) =>
      _starts(w, _alarmStarts) ||
      (w.length >= 7 && editDistance(w, 'budilnik') <= 2);
  static const _numberWords = <String, int>{
    'bir': 1,
    'ikki': 2,
    'uch': 3,
    'tort': 4,
    'besh': 5,
    'olti': 6,
    'yetti': 7,
    'sakkiz': 8,
    'toqqiz': 9,
    'on': 10,
    'yigirma': 20,
    'ottiz': 30,
    'qirq': 40,
    'ellik': 50,
    'nol': 0,
    // spoken or misheard variants
    'bech': 5,
    'pesh': 5,
    'yeti': 7,
    'sakiz': 8,
    'toqiz': 9,
    'iki': 2,
    'alti': 6,
    'tuqqiz': 9,
  };

  /// The number a word stands for ("6", "olti", "oltiga", "yigirma"), or null.
  static int? _numberOf(String w) {
    final digits = RegExp(r'^(\d{1,2})(?:ga|da|ta|dan|gacha)?$').firstMatch(w);
    if (digits != null) {
      return int.parse(digits[1]!);
    }
    var base = w;
    // "yettiyu", "sakkizu": the particle "-yu"/"-u" ("yettiyu besh" = 7:05).
    for (final s in const ['gacha', 'yu', 'dan', 'ga', 'da', 'ta', 'u']) {
      if (base.length > s.length + 1 &&
          base.endsWith(s) &&
          _numberWords.containsKey(base.substring(0, base.length - s.length))) {
        base = base.substring(0, base.length - s.length);
        break;
      }
    }
    return _numberWords[base];
  }

  /// Numbers in order of speaking; "yigirma ikki" is one number (22), "olti ottiz" two (6, 30).
  static List<int> _numbers(List<String> folded) {
    final out = <int>[];
    for (var i = 0; i < folded.length; i++) {
      final n = _numberOf(folded[i]);
      if (n == null) {
        continue;
      }
      if (n >= 10 && n % 10 == 0 && i + 1 < folded.length) {
        final next = _numberOf(folded[i + 1]);
        if (next != null && next >= 1 && next <= 9) {
          out.add(n + next);
          i++;
          continue;
        }
      }
      out.add(n);
    }
    return out;
  }

  Intent? _alarm(String text, List<String> folded) {
    if (!folded.any(_isAlarmWord)) {
      return null;
    }
    // "10 minutdan keyin": a delay, not a clock time.
    final unitAt = folded.indexWhere(
      (w) =>
          w.startsWith('minut') ||
          w.startsWith('daqiqa') ||
          w.startsWith('soatdan') ||
          w.startsWith('soatga'),
    );
    if (unitAt > 0 &&
        folded.any(
          (w) => w == 'keyin' || w == 'dan' || w.startsWith('keyin'),
        )) {
      final n = _numberOf(folded[unitAt - 1]);
      if (n != null) {
        final minutes = folded[unitAt].startsWith('soat') ? n * 60 : n;
        return Intent(
          IntentType.setAlarm,
          afterMinutes: minutes,
          normalizedText: text,
        );
      }
    }
    final nums = _numbers(folded);
    if (nums.isEmpty) {
      return Intent(
        IntentType.setAlarm,
        normalizedText: text,
      ); // time missing: asked later
    }
    var hour = nums.first;
    var minute = nums.length > 1 ? nums[1] : 0;
    final quarter = folded.any((w) => w.startsWith('chorak'));
    final before = folded.any(
      (w) => w == 'kam' || w.startsWith('qol') || w.startsWith('qoldi'),
    );
    if (folded.any((w) => w.startsWith('yarim'))) {
      minute = 30;
    } else if (quarter) {
      minute = 15;
    }
    if (before && (nums.length > 1 || quarter)) {
      // "yettiga yigirma minut qoldi", "yetti chorak kam": the time before the hour.
      minute = quarter && nums.length < 2 ? 45 : 60 - minute;
      hour = hour == 0 ? 23 : hour - 1;
    }
    if (hour > 24 || minute > 59) {
      return Intent(IntentType.setAlarm, normalizedText: text);
    }
    DayPeriod? period;
    if (folded.any(
      (w) => w.startsWith('ertalab') || w.startsWith('tong') || w == 'subh',
    )) {
      period = DayPeriod.morning;
    } else if (folded.any(
      (w) =>
          w.startsWith('kechqurun') ||
          w.startsWith('kechki') ||
          w.startsWith('kechasi') ||
          w == 'kech' ||
          w.startsWith('tunda') ||
          w.startsWith('tushdan') ||
          w.startsWith('peshin'),
    )) {
      period = DayPeriod.evening;
    }
    return Intent(
      IntentType.setAlarm,
      hour: hour,
      minute: minute,
      dayPeriod: period,
      dayOffset:
          folded.any((w) => w.startsWith('ertaga') || w.startsWith('ertang'))
          ? 1
          : 0,
      normalizedText: text,
    );
  }

  // ---- reminders (planner) ---------------------------------------------------

  /// "Soat 8 da dars qilishim kerak", "bugun soat 12 da Sardorga telefon qilishim kerak",
  /// "ertaga soat 9 da uchrashuv bor, eslatib qo'y".
  Intent? _reminder(String text, List<String> tokens, List<String> folded) {
    final needs = folded.asMap().entries.any(
      (e) =>
          e.value.startsWith('eslat') ||
          e.value.startsWith('rejala') ||
          (e.value == 'kerak' &&
              !(e.key + 1 < folded.length && folded[e.key + 1] == 'emas')),
    );
    if (!needs) {
      return null;
    }
    // The time: "soat 8", "soat o'n ikki", "8 da".
    final used = <int>{};
    int? hour;
    var minute = 0;
    for (var i = 0; i < folded.length && hour == null; i++) {
      final isSoat = folded[i] == 'soat';
      final start = isSoat ? i + 1 : i;
      if (start >= folded.length) {
        continue;
      }
      final first = _numberOf(folded[start]);
      if (first == null) {
        continue;
      }
      var end = start + 1;
      var value = first;
      if (first >= 10 && first % 10 == 0 && end < folded.length) {
        final next = _numberOf(folded[end]);
        if (next != null && next >= 1 && next <= 9) {
          value = first + next;
          end++;
        }
      }
      // "soat 8 38 da", "soat yettiyu besh da": minutes follow the hour.
      var mins = 0;
      var minEnd = end;
      if (end < folded.length) {
        final m1 = _numberOf(folded[end]);
        if (m1 != null) {
          mins = m1;
          minEnd = end + 1;
          if (m1 >= 10 && m1 % 10 == 0 && minEnd < folded.length) {
            final m2 = _numberOf(folded[minEnd]);
            if (m2 != null && m2 >= 1 && m2 <= 9) {
              mins = m1 + m2;
              minEnd++;
            }
          }
          if (mins > 59 || (minEnd < folded.length && folded[minEnd] == 'ta')) {
            mins = 0;
            minEnd = end;
          }
        }
      }
      if (minEnd > end) {
        end = minEnd;
      }
      final attached =
          RegExp(r'(ga|da)$').hasMatch(folded[end - 1]) &&
          _numberOf(folded[end - 1]) != null;
      final marked =
          attached ||
          (end < folded.length && (folded[end] == 'da' || folded[end] == 'ga'));
      if (!isSoat && !marked) {
        continue; // a bare number is not a time ("3 ta non")
      }
      if (value > 24) {
        continue;
      }
      hour = value;
      minute = mins;
      used.addAll([for (var k = i; k < end; k++) k]);
      if (marked && !attached) {
        used.add(end);
        end++;
      }
      // "soat 8 yarim da", "8 dan o'n minut o'tib" are not handled: minutes only as "N yarim".
      if (end < folded.length && folded[end].startsWith('yarim')) {
        minute = 30;
        used.add(end);
      }
    }
    if (hour == null) {
      return null;
    }
    DayPeriod? period;
    if (folded.any(
      (w) => w.startsWith('ertalab') || w.startsWith('tong') || w == 'subh',
    )) {
      period = DayPeriod.morning;
    } else if (folded.any(
      (w) =>
          w.startsWith('kechqurun') ||
          w.startsWith('kechki') ||
          w.startsWith('kechasi') ||
          w == 'kech' ||
          w.startsWith('tunda') ||
          w.startsWith('tushdan'),
    )) {
      period = DayPeriod.evening;
    }
    final tomorrow = folded.any(
      (w) => w.startsWith('ertaga') || w.startsWith('ertang'),
    );
    const drop = [
      'bugun',
      'ertaga',
      'ertang',
      'ertalab',
      'kechqurun',
      'kechasi',
      'menga',
      'eslat',
      'rejala',
      'iltimos',
    ];
    final words = <String>[];
    for (var i = 0; i < tokens.length; i++) {
      if (used.contains(i) || drop.any(folded[i].startsWith)) {
        continue;
      }
      words.add(tokens[i]);
    }
    final note = words.join(' ').trim();
    return Intent(
      IntentType.setReminder,
      hour: hour,
      minute: minute,
      dayPeriod: period,
      dayOffset: tomorrow ? 1 : 0,
      messageText: note.isEmpty ? null : note,
      normalizedText: text,
    );
  }

  // ---- currency ------------------------------------------------------------

  static String? _currencyCode(String w) {
    if (w.startsWith('dollar') ||
        w.startsWith('dolar') ||
        w == r'$' ||
        w == 'usd') {
      return 'USD';
    }
    if (w.startsWith('yevro') ||
        w.startsWith('evro') ||
        w.startsWith('euro') ||
        w == 'eur') {
      return 'EUR';
    }
    if (w.startsWith('rubl') || w == 'rub') {
      return 'RUB';
    }
    if (w.startsWith('tenge') || w == 'kzt') {
      return 'KZT';
    }
    if (w.startsWith('yuan') || w == 'cny') {
      return 'CNY';
    }
    if (w.startsWith('funt') || w == 'gbp') {
      return 'GBP';
    }
    if (w == 'som' ||
        w.startsWith('somda') ||
        w.startsWith('somga') ||
        w.startsWith('somni') ||
        w == 'uzs') {
      return 'UZS';
    }
    return null;
  }

  /// "23 u 4 dollar so'mda qancha", "1000000 so'm dollarda qancha", "dollar kursi".
  Intent? _currency(String text, List<String> folded) {
    final codes = <int, String>{};
    for (var i = 0; i < folded.length; i++) {
      final c = _currencyCode(folded[i]);
      if (c != null) {
        codes[i] = c;
      }
    }
    if (codes.isEmpty) {
      return null;
    }
    final asks = folded.any(
      (w) =>
          w.startsWith('qancha') ||
          w.startsWith('necha') ||
          w.startsWith('kurs') ||
          w.startsWith('hisobla') ||
          w.startsWith('bolad') ||
          w.startsWith('boladi') ||
          w.startsWith('turadi') ||
          w.startsWith('tursa') ||
          w.startsWith('bolyap'),
    );
    if (!asks) {
      return null;
    }
    // The first number in the sentence is the amount (none = one unit: "dollar kursi").
    double? amount;
    for (var i = 0; i < folded.length && amount == null; i++) {
      amount = parseNumberAt(folded, i)?.value;
    }
    final order = codes.keys.toList()..sort();
    final from = codes[order.first]!;
    var to = order.length > 1 ? codes[order[1]]! : 'UZS';
    if (from == to) {
      to = from == 'UZS' ? 'USD' : 'UZS';
    }
    if (from == 'UZS' && order.length == 1) {
      return null; // "so'm qancha" alone is not a question we can answer
    }
    return Intent(
      IntentType.convertCurrency,
      amount: amount ?? 1,
      currency: from,
      toCurrency: to,
      normalizedText: text,
    );
  }

  // ---- weather and prayer times -------------------------------------------

  Intent? _weather(String text, List<String> folded) {
    final has =
        folded.any(
          (w) =>
              w == 'obhavo' || w == 'havo' || w == 'obhavosi' || w == 'havosi',
        ) ||
        (folded.contains('ob') && folded.contains('havo'));
    if (!has) {
      return null;
    }
    // "Googleda ob-havo qidir" is a web search (the laptop's browser), not a weather answer.
    if (folded.any(
      (w) =>
          w.startsWith('qidir') ||
          w.contains('gugl') ||
          w.contains('google') ||
          w.contains('brauzer'),
    )) {
      return null;
    }
    final strong =
        folded.any((w) => w == 'obhavo' || w == 'obhavosi') ||
        (folded.contains('ob') && folded.contains('havo'));
    const asks = [
      'qanday',
      'boladi',
      'issiq',
      'sovuq',
      'yomgir',
      'harorat',
      'ayt',
    ];
    if (!strong && !folded.any((w) => asks.any(w.startsWith))) {
      return null; // "bugun havo yaxshi" is only a remark
    }
    final tomorrow = folded.any(
      (w) => w.startsWith('ertaga') || w.startsWith('ertang'),
    );
    return Intent(
      IntentType.tellWeather,
      dayOffset: tomorrow ? 1 : 0,
      normalizedText: text,
    );
  }

  Intent? _prayer(String text, List<String> folded) {
    Prayer? which;
    var found = false;
    for (final w in folded) {
      if (w.startsWith('bomdod') ||
          w.startsWith('saharlik') ||
          w.startsWith('saharga') ||
          w == 'fajr') {
        which = Prayer.fajr;
        found = true;
      } else if (w.startsWith('peshin')) {
        which = Prayer.dhuhr;
        found = true;
      } else if (w == 'asr' ||
          w.startsWith('asrni') ||
          w.startsWith('asrga') ||
          w.startsWith('asrning')) {
        which = Prayer.asr;
        found = true;
      } else if (w.startsWith('shom') || w.startsWith('iftor')) {
        which = Prayer.maghrib;
        found = true;
      } else if (w.startsWith('xufton') ||
          w.startsWith('hufton') ||
          w.startsWith('khufton') ||
          w.startsWith('qufton')) {
        which = Prayer.isha;
        found = true;
      } else if (w.startsWith('namoz') || w.startsWith('azon')) {
        found = true;
      }
    }
    // "quyosh chiqishi" / "quyosh qachon chiqadi"
    if (folded.any((w) => w.startsWith('quyosh')) &&
        folded.any((w) => w.startsWith('chiq'))) {
      return Intent(
        IntentType.tellPrayer,
        prayer: Prayer.sunrise,
        normalizedText: text,
      );
    }
    if (!found) {
      return null;
    }
    // "shom" alone could be the evening ("shomda"): needs a question word or a prayer word.
    final asks = folded.any(
      (w) =>
          w.startsWith('qachon') ||
          w.startsWith('nech') ||
          w.startsWith('vaqt') ||
          w.startsWith('qancha') ||
          w.startsWith('keyingi') ||
          w.startsWith('qaysi') ||
          w.startsWith('namoz') ||
          w.startsWith('azon'),
    );
    if (!asks) {
      return null;
    }
    final next = folded.any(
      (w) => w.startsWith('keyingi') || w.startsWith('navbatdagi'),
    );
    return Intent(
      IntentType.tellPrayer,
      prayer: next ? null : which,
      normalizedText: text,
    );
  }

  // ---- close all apps / play a video --------------------------------------

  Intent? _closeApps(String text, List<String> folded) {
    const closeVerbs = {
      'yop',
      'yoping',
      'yopib',
      'yopgin',
      'tozala',
      'tozalab',
      'tozalang',
      'ochir',
      'ochirib',
      'toxtat',
    };
    const allWords = {
      'hamma',
      'hammasini',
      'barcha',
      'barchasini',
      'hammani',
      'hamasini',
    };
    final hasApps = folded.any(
      (w) =>
          w.startsWith('ilova') ||
          w.startsWith('dastur') ||
          w.startsWith('app'),
    );
    if (hasApps &&
        folded.any(closeVerbs.contains) &&
        folded.any(allWords.contains)) {
      return Intent(IntentType.closeApps, normalizedText: text);
    }
    return null;
  }

  /// "Google Chrome ni yop", "telegramni va fayllarni yop": the words around the verb name the
  /// app(s); "va" between them is kept for the caller to split on.
  Intent? _closeApp(String text, List<String> tokens, List<String> folded) {
    const verbs = {'yop', 'yoping', 'yopib', 'yopgin', 'yopsin'};
    final at = folded.indexWhere(verbs.contains);
    if (at < 0) return null;
    final name = <String>[
      for (var i = 0; i < tokens.length; i++)
        if (i != at && !openFillers.contains(folded[i])) tokens[i],
    ];
    if (name.isEmpty) return null;
    return Intent(
      IntentType.closeApp,
      appQuery: name.join(' '),
      normalizedText: text,
    );
  }

  static const _youtubeStarts = [
    'youtube',
    'yutub',
    'yutyub',
    'yotub',
    'utub',
    'yutiub',
  ];
  static const _playFillers = {
    'qoyib',
    'qoy',
    'qoying',
    'qoygin',
    'ber',
    'bering',
    'bergin',
    'top',
    'topib',
    'qidir',
    'qidirib',
    'qidiring',
    'och',
    'ochib',
    'chaqir',
    'iltimos',
    'menga',
    'ijro',
    'ishga',
    'tushir',
    'tushiring',
    'tushirib',
    'kir',
    'kiring',
    'oching',
    'et',
    'eshitaman',
    'korsat',
    'korsating',
    'qo',
    'ni',
  };

  Intent? _playVideo(String text, List<String> tokens, List<String> folded) {
    if (!folded.any((w) => _starts(w, _youtubeStarts))) {
      return null;
    }
    final words = <String>[
      for (var i = 0; i < tokens.length; i++)
        if (!_starts(folded[i], _youtubeStarts) &&
            !_playFillers.contains(folded[i]) &&
            folded[i] != 'dan' &&
            folded[i] != 'da')
          tokens[i],
    ];
    if (words.isEmpty) {
      return null; // "YouTube'ni och": just open the app
    }
    {
      // The object carries -ni ("Jo'rayevni"): the search does not need it.
      final last = words.last;
      if (last.length > 4 && last.endsWith('ni')) {
        words[words.length - 1] = last.substring(0, last.length - 2);
      }
    }
    return Intent(
      IntentType.playVideo,
      searchQuery: words.join(' '),
      normalizedText: text,
    );
  }

  // ---- folders (laptop) ----------------------------------------------------

  /// "Desktop papkasini och", "Loyihalar papkasini och", "Yuklamalar papkasi".
  Intent? _folder(String text, List<String> tokens, List<String> folded) {
    if (!folded.any((w) => _starts(w, folderStarts))) {
      return null;
    }
    final name = <String>[
      for (var i = 0; i < tokens.length; i++)
        if (!_starts(folded[i], folderStarts) &&
            !_isOpenVerb(folded[i]) &&
            !openFillers.contains(folded[i]) &&
            !webFillers.contains(folded[i]))
          tokens[i],
    ];
    if (!folded.any(_isOpenVerb) && name.isEmpty) {
      return null;
    }
    return Intent(
      IntentType.openFolder,
      searchQuery: name.join(' '),
      normalizedText: text,
    );
  }

  // ---- web (laptop browser) ------------------------------------------------

  static bool _isOpenVerb(String w) => openVerbs.contains(w);

  /// Drops a case ending the model glued on: "youtubeni" -> "youtube", "uzga" -> "uz".
  static String _bare(String w) {
    for (final end in const ['ni', 'ga', 'da', 'dan', 'ning', 'ga']) {
      if (w.length > end.length + 1 && w.endsWith(end)) {
        return w.substring(0, w.length - end.length);
      }
    }
    return w;
  }

  Intent? _web(String text, List<String> tokens, List<String> folded) {
    bool any(List<String> starts) => folded.any((w) => _starts(w, starts));
    final google = any(googleStarts);
    final browser = any(browserStarts);
    final search = any(searchStarts);
    final open = folded.any(_isOpenVerb);
    // What is left once the browser, the verbs and the fillers are taken away.
    final rest = <String>[
      for (var i = 0; i < tokens.length; i++)
        if (!_starts(folded[i], googleStarts) &&
            !_starts(folded[i], browserStarts) &&
            !_starts(folded[i], searchStarts) &&
            !_isOpenVerb(folded[i]) &&
            !webFillers.contains(folded[i]) &&
            !openFillers.contains(folded[i]))
          folded[i],
    ];
    // An address: "kun uz", "www google com", "gmail com" (the dot is lost in the transcript).
    final bare = [for (final w in rest) _bare(w)];
    final tld = bare.lastIndexWhere(topLevelDomains.contains);
    if (tld > 0 &&
        (open || browser || folded.any((w) => w.startsWith('sayt')))) {
      final name = bare.sublist(0, tld + 1).where((w) => w != 'www').toList();
      if (name.length >= 2) {
        return Intent(
          IntentType.openWebsite,
          searchQuery: name.join('.'),
          normalizedText: text,
        );
      }
    }
    // "Chrome'da YouTubeni och", "Googleda Gmailni och": a site everybody knows by name.
    if ((browser || google) && open && bare.length == 1) {
      final site =
          knownSites[bare.single] ??
          (bare.single.startsWith('youtub') || bare.single.startsWith('yutub')
              ? 'youtube.com'
              : null);
      if (site != null) {
        return Intent(
          IntentType.openWebsite,
          searchQuery: site,
          normalizedText: text,
        );
      }
    }
    // YouTube commands stay with [_playVideo].
    if (folded.any((w) => _starts(w, _youtubeStarts))) {
      return null;
    }
    // "Google'da ob havo qidir", "Toshkent ob havosini qidirib ber", "Chrome'da ... qidir".
    if ((search || (google && !open)) && rest.isNotEmpty) {
      final words = List.of(rest);
      final last = words.last;
      if (last.length > 4 && last.endsWith('ni')) {
        words[words.length - 1] = last.substring(0, last.length - 2);
      }
      return Intent(
        IntentType.webSearch,
        searchQuery: words.join(' '),
        normalizedText: text,
      );
    }
    return null;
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

  /// "Telefonni ovozsiz rejimga o'tkaz", "bezzvuk qil", "bezzvukdan chiqar", "ovozli rejimga o'tkaz".
  Intent? _silent(String text, List<String> folded) {
    bool isSilentWord(String w) =>
        w.startsWith('bezzvuk') ||
        w.startsWith('bezvuk') ||
        w.startsWith('bezzvuq') ||
        w.startsWith('ovozsiz') ||
        w.startsWith('bezovoz') ||
        w.startsWith('tinchrejim');
    final silent = folded.any(isSilentWord);
    final loud =
        folded.any((w) => w.startsWith('ovozli')) &&
        folded.any((w) => w.startsWith('rejim'));
    if (!silent && !loud) {
      return null;
    }
    // "bezzvukdan chiqar", "bezzvukni o'chir", "ovozsiz rejimdan chiqar", "ovozli rejimga o'tkaz".
    final leave =
        loud ||
        folded.any(
          (w) =>
              w.startsWith('chiq') ||
              w.startsWith('ochir') ||
              w.startsWith('bekor') ||
              (isSilentWord(w) && w.endsWith('dan')) ||
              w == 'rejimdan',
        );
    return Intent(IntentType.silentMode, turnOn: !leave, normalizedText: text);
  }

  /// "Skrinshot ol", "screenshot olib qo'y", "ekran rasmini ol".
  Intent? _screenshot(String text, List<String> folded) {
    final named = folded.any(
      (w) =>
          w.startsWith('skrin') ||
          w.startsWith('screen') ||
          w.startsWith('skrenshot') ||
          w.startsWith('skrinshot'),
    );
    final viaPicture =
        folded.any((w) => w.startsWith('ekran')) &&
        folded.any((w) => w.startsWith('rasm'));
    if (!named && !viaPicture) {
      return null;
    }
    return Intent(IntentType.screenshot, normalizedText: text);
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
    var hotspot = false;
    var data = false;
    for (var i = 0; i < folded.length; i++) {
      final w = folded[i];
      if (_starts(w, wifiStarts) ||
          // "Wi fayni", "vay fayni", "uay fay" (the model splits the word).
          (wifiFirstHalves.contains(w) &&
              i + 1 < folded.length &&
              (folded[i + 1].startsWith('fi') ||
                  folded[i + 1].startsWith('fa')))) {
        target = SystemTarget.wifi;
      } else if (_starts(w, bluetoothStarts)) {
        target = SystemTarget.bluetooth;
      } else if (_starts(w, hotspotStarts) ||
          (w.startsWith('faol') &&
              folded.skip(i).any((x) => x.startsWith('nuqta')))) {
        hotspot = true;
      } else if (_starts(w, mobileDataStarts) ||
          (w.startsWith('mobil') &&
              i + 1 < folded.length &&
              _starts(folded[i + 1], mobileDataAfterMobil))) {
        data = true;
      } else if (_starts(w, flashlightStarts)) {
        target = SystemTarget.flashlight;
      }
    }
    // "Mobil internetni tarqat" shares the internet: the hotspot wins over mobile data.
    if (hotspot) {
      target = SystemTarget.hotspot;
    } else if (data) {
      target = SystemTarget.mobileData;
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

    // "88 957 66 71 ga telefon qil": a dictated number instead of a name.
    final phone = parseSpokenPhone(folded);
    if (phone != null) {
      return Intent(
        IntentType.call,
        phoneNumber: phone.number,
        normalizedText: text,
      );
    }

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

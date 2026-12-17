import 'normalizer.dart';
import 'similarity.dart';
import 'suffix_stripper.dart';

/// An installed app that can be launched.
class AppInfo {
  const AppInfo({required this.label, required this.packageName});

  final String label;
  final String packageName;

  @override
  String toString() => 'AppInfo($label, $packageName)';
}

class AppMatch {
  const AppMatch(this.app, this.score);

  final AppInfo app;
  final double score;
}

/// What people say for apps whose installed name differs (or is in English).
/// Key: spoken word (folded Latin). Value: fragments looked for in the package name
/// or the label, best first.
const appSynonyms = <String, List<String>>{
  'kamera': ['camera'],
  'sozlamalar': ['com.android.settings', 'settings'],
  'sozlama': ['com.android.settings', 'settings'],
  'galereya': ['gallery', 'photos'],
  'rasmlar': ['gallery', 'photos'],
  'kalkulyator': ['calculator'],
  'hisoblagich': ['calculator'],
  'soat': ['deskclock', 'clock'],
  'budilnik': ['deskclock', 'clock'],
  'signal': ['deskclock', 'clock'],
  'kontaktlar': ['contacts'],
  'kontakt': ['contacts'],
  'telefon': ['dialer', 'phone'],
  'xabarlar': ['messaging', 'mms', 'messages'],
  'smslar': ['messaging', 'mms', 'messages'],
  'xarita': ['maps'],
  'xaritalar': ['maps'],
  'karta': ['maps'],
  'brauzer': ['chrome', 'sbrowser', 'browser'],
  'internet': ['chrome', 'sbrowser', 'browser'],
  'yutub': ['youtube'],
  'vatsap': ['whatsapp'],
  'vatsapp': ['whatsapp'],
  'uotsap': ['whatsapp'],
  'feysbuk': ['facebook.katana', 'facebook'],
  'fayzbuk': ['facebook.katana', 'facebook'],
  'gugl': ['google'],
  'pochta': ['gmail', 'mail'],
  'musiqa': ['music'],
  'pleyer': ['music'],
  'kalendar': ['calendar'],
  'taqvim': ['calendar'],
  'fayllar': ['myfiles', 'files', 'documentsui'],
  'fayl': ['myfiles', 'files', 'documentsui'],
  'playmarket': ['vending'],
  'plemarket': ['vending'],
  'yandeks': ['yandex'],
  'taksi': ['taxi'],
  'zoom': ['zoom'],
  'skayp': ['skype'],
  'viber': ['viber'],
  'tiktok': ['tiktok', 'musically'],
};

/// Finds the installed app the user meant. Opening an app is harmless, so the best match is used
/// without asking; anything weak is rejected.
class AppResolver {
  AppResolver(
    this.apps, {
    this.minScore = 0.7,
    this.stripper = const SuffixStripper(),
  });

  final List<AppInfo> apps;
  final double minScore;
  final SuffixStripper stripper;

  static String _key(String s) => fold(normalize(s)).replaceAll(' ', '');

  AppMatch? resolve(String query) {
    final raw = _key(query);
    if (raw.isEmpty) {
      return null;
    }
    // "telegramni" -> "telegram": try the word as spoken and with its ending removed.
    final spoken = <String>{raw};
    final words = normalize(query).split(' ');
    if (words.isNotEmpty) {
      final head = words.sublist(0, words.length - 1).map(fold).join();
      final stem = fold(stripper.best(words.last).root);
      spoken.add('$head$stem');
    }

    AppMatch? best;
    var bestRank = 1 << 30;
    for (final app in apps) {
      final label = _key(app.label);
      final package = app.packageName.toLowerCase();
      for (final q in spoken) {
        var score = _labelScore(label, q);
        final rank = package.length;
        final fragments = appSynonyms[q];
        if (fragments != null) {
          for (var i = 0; i < fragments.length; i++) {
            if (package.contains(fragments[i]) ||
                label.contains(fragments[i])) {
              if (score < 0.95 - 0.01 * i) {
                score = 0.95 - 0.01 * i;
              }
              break;
            }
          }
        }
        if (score < minScore) {
          continue;
        }
        // Higher score wins; at equal score the shorter package (the main app, not a helper).
        if (best == null ||
            score > best.score ||
            (score == best.score && rank < bestRank)) {
          best = AppMatch(app, score);
          bestRank = rank;
        }
      }
    }
    return best;
  }

  static double _labelScore(String label, String q) {
    if (label.isEmpty || q.isEmpty) {
      return 0;
    }
    if (label == q) {
      return 1;
    }
    if (q.length >= 4 && (label.startsWith(q) || q.startsWith(label))) {
      return 0.9;
    }
    if (q.length >= 4 && label.contains(q)) {
      return 0.85;
    }
    final d = editDistance(label, q);
    final allowed = q.length >= 7 ? 2 : (q.length >= 5 ? 1 : 0);
    if (d <= allowed) {
      return 0.85 - 0.05 * d;
    }
    return 0;
  }
}

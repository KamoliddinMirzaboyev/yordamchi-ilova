import 'normalizer.dart';

/// Which letter the stem must end with for a suffix rule to apply.
enum StemEnd { any, vowel, consonant, k, q }

enum SuffixKind { caseMarker, possessive }

/// One suffix rule. All Uzbek morphology lives in the tables below, not in code.
class SuffixRule {
  const SuffixRule(this.suffix, this.kind, {this.stemEnd = StemEnd.any});

  final String suffix;
  final SuffixKind kind;
  final StemEnd stemEnd;

  bool accepts(String stem) {
    if (stem.length < 2) return false;
    final last = stem[stem.length - 1];
    switch (stemEnd) {
      case StemEnd.any:
        return true;
      case StemEnd.vowel:
        return 'aeiou'.contains(last);
      case StemEnd.consonant:
        return !'aeiou\''.contains(last);
      case StemEnd.k:
        return last == 'k';
      case StemEnd.q:
        return last == 'q';
    }
  }
}

/// Case endings: -ning (genitive), -ni (accusative), -ga/-ka/-qa (dative),
/// -da (locative), -dan (ablative), -dek/-day (similitude).
const caseRules = <SuffixRule>[
  SuffixRule('ning', SuffixKind.caseMarker),
  SuffixRule('ni', SuffixKind.caseMarker),
  SuffixRule('ga', SuffixKind.caseMarker),
  SuffixRule('ka', SuffixKind.caseMarker, stemEnd: StemEnd.k),
  SuffixRule('qa', SuffixKind.caseMarker, stemEnd: StemEnd.q),
  SuffixRule('dan', SuffixKind.caseMarker),
  SuffixRule('da', SuffixKind.caseMarker),
  SuffixRule('dek', SuffixKind.caseMarker),
  SuffixRule('day', SuffixKind.caseMarker),
];

/// Possessive endings. The vowel/consonant split is Uzbek vowel harmony:
/// "aka"+m (vowel stem) but "do'st"+im (consonant stem).
const possessiveRules = <SuffixRule>[
  SuffixRule('m', SuffixKind.possessive, stemEnd: StemEnd.vowel),
  SuffixRule('ng', SuffixKind.possessive, stemEnd: StemEnd.vowel),
  SuffixRule('si', SuffixKind.possessive, stemEnd: StemEnd.vowel),
  SuffixRule('miz', SuffixKind.possessive, stemEnd: StemEnd.vowel),
  SuffixRule('ngiz', SuffixKind.possessive, stemEnd: StemEnd.vowel),
  SuffixRule('im', SuffixKind.possessive, stemEnd: StemEnd.consonant),
  SuffixRule('ing', SuffixKind.possessive, stemEnd: StemEnd.consonant),
  SuffixRule('imiz', SuffixKind.possessive, stemEnd: StemEnd.consonant),
  SuffixRule('ingiz', SuffixKind.possessive, stemEnd: StemEnd.consonant),
];

/// Kinship and relational words a user can say with a possessive ("akam").
/// Possessives are stripped ONLY from these, so names such as "Karim" or
/// "Rustam" are never cut into "kar" / "rusta".
/// Each entry is a root plus optional spoken stems with a dropped vowel
/// (singil -> singlim).
const relationalRoots = <String, List<String>>{
  'aka': [],
  'uka': [],
  'opa': [],
  'singil': ['singl'],
  'ota': [],
  'ona': [],
  'aya': [],
  'buva': [],
  'buvi': [],
  'bobo': [],
  'momo': [],
  'dada': [],
  'amaki': [],
  "tog'a": [],
  'xola': [],
  'amma': [],
  'qiz': [],
  "o'g'il": ["o'g'l"],
  'bola': [],
  'farzand': [],
  'xotin': [],
  'er': [],
  'kelin': [],
  'kuyov': [],
  'qaynota': [],
  'qaynona': [],
  'jiyan': [],
  'nevara': [],
  "do'st": [],
  'dugona': [],
  'oshna': [],
  'ustoz': [],
  'boshliq': [],
  "xo'jayin": [],
  'hamkasb': [],
  "qo'shni": [],
  'haydovchi': [],
  'shifokor': [],
  'doktor': [],
};

final Map<String, String> _stemToRoot = {
  for (final e in relationalRoots.entries) ...{
    fold(e.key): e.key,
    for (final alt in e.value) fold(alt): e.key,
  },
};

/// Result of splitting one word into root + possessive + case ending.
class StemAnalysis {
  const StemAnalysis({
    required this.word,
    required this.root,
    this.possessive,
    this.caseSuffix,
    this.isRelational = false,
  });

  final String word;
  final String root;
  final String? possessive;
  final String? caseSuffix;

  /// True when [root] is in [relationalRoots] (aka, ona, do'st, ...).
  final bool isRelational;

  @override
  String toString() =>
      'StemAnalysis($word -> $root +${possessive ?? '-'} +${caseSuffix ?? '-'}'
      '${isRelational ? ', relational' : ''})';
}

/// Splits Uzbek words into root, possessive and case suffix using the rule tables.
class SuffixStripper {
  const SuffixStripper();

  /// All plausible analyses of [word] (already normalized), best first:
  /// relational words with the most suffixes removed, then plain stems, then the bare word.
  List<StemAnalysis> analyze(String word) {
    final options = <(String, String?)>[(word, null)];
    for (final rule in caseRules) {
      if (!word.endsWith(rule.suffix)) continue;
      final stem = word.substring(0, word.length - rule.suffix.length);
      if (rule.accepts(stem)) options.add((stem, rule.suffix));
    }

    final found = <StemAnalysis>[];
    for (final (stem, caseSuffix) in options) {
      final root = _stemToRoot[fold(stem)];
      found.add(
        StemAnalysis(
          word: word,
          root: root ?? stem,
          caseSuffix: caseSuffix,
          isRelational: root != null,
        ),
      );
      for (final rule in possessiveRules) {
        if (!stem.endsWith(rule.suffix)) continue;
        final rest = stem.substring(0, stem.length - rule.suffix.length);
        if (!rule.accepts(rest)) continue;
        final relational = _stemToRoot[fold(rest)];
        if (relational == null) continue;
        found.add(
          StemAnalysis(
            word: word,
            root: relational,
            possessive: rule.suffix,
            caseSuffix: caseSuffix,
            isRelational: true,
          ),
        );
      }
    }

    int rank(StemAnalysis a) =>
        (a.isRelational ? 100 : 0) +
        (a.possessive != null ? 2 : 0) +
        (a.caseSuffix != null ? 1 : 0);
    final indexed = found.indexed.toList()
      ..sort((x, y) {
        final byRank = rank(y.$2).compareTo(rank(x.$2));
        return byRank != 0 ? byRank : x.$1.compareTo(y.$1);
      });
    return [for (final e in indexed) e.$2];
  }

  /// The most likely analysis of [word].
  StemAnalysis best(String word) => analyze(word).first;

  /// True if [word] ends in a dative suffix (-ga/-ka/-qa): "akamga", "Sardorga".
  bool hasDative(String word) => analyze(word).any(
    (a) => a.caseSuffix == 'ga' || a.caseSuffix == 'ka' || a.caseSuffix == 'qa',
  );

  /// True if [word] is, or is a possessive/case form of, a relational word ("akam", "onamga").
  bool isRelational(String word) => analyze(word).any((a) => a.isRelational);

  /// Candidate base forms of a (possibly multi-word) [phrase]. Suffixes live on the
  /// last word only: "sardor karimovga" -> ["sardor karimov", "sardor karimovga"].
  List<String> phraseForms(String phrase) {
    final tokens = normalize(phrase)
        .split(' ')
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return const [];
    final prefix = tokens.sublist(0, tokens.length - 1).join(' ');
    final roots = <String>{};
    for (final a in analyze(tokens.last)) {
      roots.add(a.root);
      if (!a.isRelational) roots.add(tokens.last);
    }
    return [for (final r in roots) prefix.isEmpty ? r : '$prefix $r'];
  }
}

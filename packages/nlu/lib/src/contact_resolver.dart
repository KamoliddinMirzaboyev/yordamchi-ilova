import 'normalizer.dart';
import 'similarity.dart';
import 'suffix_stripper.dart';

/// A device contact. The app maps its own contact model to this one.
class Contact {
  const Contact({
    required this.id,
    required this.displayName,
    this.phoneNumber,
  });

  final String id;
  final String displayName;
  final String? phoneNumber;

  @override
  String toString() => 'Contact($id, $displayName)';
}

/// A user-defined nickname ("akam") pointing at a contact id.
class Alias {
  const Alias(this.alias, this.contactId);

  final String alias;
  final String contactId;
}

enum MatchSource { alias, fuzzy }

class ContactCandidate {
  const ContactCandidate({
    required this.contact,
    required this.score,
    required this.source,
    this.exactName = false,
  });

  final Contact contact;

  /// 0..1; aliases score 1.
  final double score;
  final MatchSource source;

  /// The query equals the whole display name (not just one word of it).
  final bool exactName;

  @override
  String toString() =>
      'Candidate(${contact.displayName}, ${score.toStringAsFixed(3)}, ${source.name})';
}

enum ResolveStatus {
  /// One clear winner. The app still confirms by voice before calling.
  resolved,

  /// Unsure: ask the user to choose among [ResolveResult.candidates].
  ambiguous,

  /// Nothing close enough.
  notFound,
}

class ResolveResult {
  const ResolveResult(this.status, this.candidates);

  final ResolveStatus status;

  /// Best first. For [ResolveStatus.resolved] the first one is the winner.
  final List<ContactCandidate> candidates;

  ContactCandidate? get best => candidates.isEmpty ? null : candidates.first;

  @override
  String toString() => 'ResolveResult($status, $candidates)';
}

class ResolverConfig {
  const ResolverConfig({
    this.threshold = 0.9,
    this.margin = 0.04,
    this.minCandidateScore = 0.7,
    this.maxCandidates = 12,
  });

  /// Top score below this is never auto-accepted.
  final double threshold;

  /// If the runner-up is closer than this to the winner, the result is ambiguous.
  final double margin;

  /// Candidates below this are not even offered to the user.
  final double minCandidateScore;

  final int maxCandidates;
}

/// Maps spoken contact words to a device contact.
///
/// 1. User aliases first (exact, suffix-insensitive).
/// 2. Then fuzzy matching on names (Jaro-Winkler + phonetic key).
/// Unsure results are [ResolveStatus.ambiguous]; the app must ask, never guess.
class ContactResolver {
  ContactResolver({
    required List<Contact> contacts,
    List<Alias> aliases = const [],
    this.config = const ResolverConfig(),
    this.stripper = const SuffixStripper(),
  }) : _contacts = contacts,
       _byId = {for (final c in contacts) c.id: c},
       _aliasForms = [
         for (final a in aliases) (_keys(stripper, a.alias), a.contactId),
       ],
       _nameTokens = {for (final c in contacts) c.id: _tokens(c.displayName)};

  final ResolverConfig config;
  final SuffixStripper stripper;
  final List<Contact> _contacts;
  final Map<String, Contact> _byId;
  final List<(Set<String>, String)> _aliasForms;
  final Map<String, List<String>> _nameTokens;

  static List<String> _tokens(String s) =>
      fold(normalize(s)).split(' ').where((t) => t.isNotEmpty).toList();

  static Set<String> _keys(SuffixStripper stripper, String phrase) => {
    for (final f in stripper.phraseForms(phrase)) fold(f),
  };

  ResolveResult resolve(String query) {
    final forms = _keys(stripper, query);
    if (forms.isEmpty) return const ResolveResult(ResolveStatus.notFound, []);

    final byAlias = _resolveAlias(forms);
    if (byAlias != null) return byAlias;
    return _resolveFuzzy(forms);
  }

  ResolveResult? _resolveAlias(Set<String> forms) {
    final hits = <String>{};
    for (final (keys, contactId) in _aliasForms) {
      if (keys.any(forms.contains) && _byId.containsKey(contactId)) {
        hits.add(contactId);
      }
    }
    if (hits.isEmpty) return null;
    final candidates = [
      for (final id in hits)
        ContactCandidate(
          contact: _byId[id]!,
          score: 1,
          source: MatchSource.alias,
        ),
    ];
    return ResolveResult(
      candidates.length == 1 ? ResolveStatus.resolved : ResolveStatus.ambiguous,
      candidates,
    );
  }

  ResolveResult _resolveFuzzy(Set<String> forms) {
    final scored = <ContactCandidate>[];
    for (final contact in _contacts) {
      final name = _nameTokens[contact.id]!;
      if (name.isEmpty) {
        continue;
      }
      var best = 0.0;
      var exact = false;
      for (final form in forms) {
        final q = form.split(' ');
        var sum = 0.0;
        for (final qt in q) {
          var top = 0.0;
          for (final nt in name) {
            final s = nameSimilarity(qt, nt);
            if (s > top) top = s;
          }
          sum += top;
        }
        final score = sum / q.length;
        if (score > best) best = score;
        if (form == name.join(' ')) exact = true;
      }
      if (best >= config.minCandidateScore) {
        scored.add(
          ContactCandidate(
            contact: contact,
            score: best,
            source: MatchSource.fuzzy,
            exactName: exact,
          ),
        );
      }
    }
    if (scored.isEmpty) return const ResolveResult(ResolveStatus.notFound, []);

    scored.sort((a, b) => b.score.compareTo(a.score));
    final top = scored.first;
    final close = [
      for (final c in scored)
        if (top.score - c.score < config.margin) c,
    ];

    // An exact full-name match beats contacts that only share a word with the query
    // ("Sardor" vs "Sardor Karimov").
    final exactOnes = close.where((c) => c.exactName).toList();
    if (top.score >= config.threshold && exactOnes.length == 1) {
      return ResolveResult(ResolveStatus.resolved, [
        exactOnes.first,
        ...scored.where((c) => c != exactOnes.first),
      ]);
    }
    if (top.score < config.threshold || close.length > 1) {
      final shown = close.length > 1 && top.score >= config.threshold
          ? close
          : scored;
      return ResolveResult(
        ResolveStatus.ambiguous,
        shown.take(config.maxCandidates).toList(),
      );
    }
    return ResolveResult(
      ResolveStatus.resolved,
      scored.take(config.maxCandidates).toList(),
    );
  }
}

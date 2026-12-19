import 'dart:io';

import 'package:nlu/nlu.dart';

/// Folders people name in Uzbek or English, as they are called on a laptop (XDG names).
/// Key: spoken word (folded Latin); value: the folder's real name in the home directory.
const wellKnownFolders = <String, String>{
  'desktop': 'Desktop',
  'dastop': 'Desktop',
  'stol': 'Desktop',
  'ish': 'Desktop',
  'yuklamalar': 'Downloads',
  'yuklab': 'Downloads',
  'download': 'Downloads',
  'downloads': 'Downloads',
  'zagruzka': 'Downloads',
  'hujjatlar': 'Documents',
  'documents': 'Documents',
  'dokument': 'Documents',
  'rasmlar': 'Pictures',
  'pictures': 'Pictures',
  'rasm': 'Pictures',
  'musiqa': 'Music',
  'musiqalar': 'Music',
  'music': 'Music',
  'videolar': 'Videos',
  'video': 'Videos',
  'videos': 'Videos',
  'home': '',
  'uy': '',
};

/// A folder the user can name by voice.
class FolderMatch {
  const FolderMatch(this.name, this.path, this.score);

  final String name;
  final String path;
  final double score;
}

/// Finds a folder by the name the user said ("Desktop", "Loyihalar", "Yuklamalar") in their
/// home directory and the folders below it (a few levels deep, hidden and build folders skipped).
class FolderFinder {
  FolderFinder({required this.home, this.maxDepth = 3, this.maxFolders = 6000});

  final String home;
  final int maxDepth;
  final int maxFolders;

  static const _skip = {
    'node_modules',
    'build',
    'target',
    'snap',
    'venv',
    'appdata',
    'cache',
    'pub-cache',
  };

  /// The best folder for [query], or null when nothing is close enough.
  FolderMatch? find(String query) {
    final words = query
        .split(RegExp(r'\s+'))
        .map((w) => fold(normalize(w)))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) {
      return null;
    }
    final spoken = words.join(' ');
    // "Desktop", "Yuklamalar" and friends: the real name of the standard folder.
    final known = wellKnownFolders[spoken] ?? wellKnownFolders[words.first];
    if (known != null) {
      final path = known.isEmpty ? home : _join(home, known);
      if (Directory(path).existsSync()) {
        return FolderMatch(known.isEmpty ? 'Home' : known, path, 1);
      }
    }
    FolderMatch? best;
    var seen = 0;
    void walk(Directory dir, int depth) {
      if (depth > maxDepth || seen > maxFolders) return;
      final List<FileSystemEntity> children;
      try {
        children = dir.listSync(followLinks: false);
      } on FileSystemException {
        return;
      }
      final sub = <Directory>[];
      for (final e in children) {
        if (e is! Directory) continue;
        final name = e.uri.pathSegments.lastWhere(
          (s) => s.isNotEmpty,
          orElse: () => '',
        );
        if (name.isEmpty ||
            name.startsWith('.') ||
            _skip.contains(name.toLowerCase())) {
          continue;
        }
        seen++;
        final score = _score(spoken, name);
        // Shallower wins a tie: "~/Loyihalar" before "~/Desktop/old/Loyihalar".
        if (score >= 0.88 && (best == null || score > best!.score + 0.001)) {
          best = FolderMatch(name, e.path, score);
        }
        sub.add(e);
      }
      for (final d in sub) {
        walk(d, depth + 1);
      }
    }

    walk(Directory(home), 1);
    return best;
  }

  static double _score(String spoken, String name) {
    final target = name.split(RegExp(r'[\s_\-.]+')).join(' ');
    var s = nameSimilarity(spoken, target);
    // "loyihalar" for "Loyihalar", "mening loyihalarim" for "Loyihalarim"...
    final a = fold(normalize(spoken)).replaceAll(' ', '');
    final b = fold(normalize(target)).replaceAll(' ', '');
    if (a == b) s = 1;
    return s;
  }

  static String _join(String a, String b) => a.endsWith(Platform.pathSeparator)
      ? '$a$b'
      : '$a${Platform.pathSeparator}$b';
}

// Command-line demo: printing is its output, and relative imports keep it
// runnable with plain `dart` (no Flutter SDK).
// ignore_for_file: avoid_print, avoid_relative_lib_imports

// Shows Levenshtein edit distance and the three places Owli uses it:
// answer grading, search, and merging misspelled keywords in the concept
// graph.
//
//   dart tools/edit_distance/edit_distance_demo.dart
//   dart tools/edit_distance/edit_distance_demo.dart kitten sitting
//
// Plain Dart only: no Flutter SDK needed.

import '../../lib/core/algorithms/edit_distance.dart';
import '../../lib/core/algorithms/fuzzy_search.dart';
import '../../lib/features/flashcards/domain/models/flashcard.dart';
import '../concept_graph/sample_deck.dart';

void main(List<String> args) {
  final String a = args.length == 2 ? args[0] : 'algoritm';
  final String b = args.length == 2 ? args[1] : 'algorithm';

  print('== 1. Dynamic-programming table: "$a" -> "$b" ==');
  _printTable(a, b);
  print(
    'Distance: ${EditDistance.distance(a, b)}  '
    '(allowed for this length: '
    '${EditDistance.allowedEdits(a.length < b.length ? a.length : b.length)})  '
    'typo match: ${EditDistance.isTypoOf(a, b)}\n',
  );

  print('== 2. Offline answer grading (pass = 45% of keywords covered) ==');
  const String expected =
      'Photosynthesis converts sunlight into chemical energy.';
  print('Expected: "$expected"');
  for (final String answer in <String>[
    'photosynthesys converts sunlite to chemicle energi',
    'Fotosynthesis makes sugar from water.',
    'Plants absorb water through their roots.',
  ]) {
    final Set<String> want = _gradingKeywords(expected);
    final Set<String> got = _gradingKeywords(answer);
    final double before = want.intersection(got).length / want.length;
    final double after =
        want
            .where(
              (String k) => got.any((String w) => EditDistance.isTypoOf(k, w)),
            )
            .length /
        want.length;
    print('  "$answer"');
    print(
      '     exact match: ${_pct(before)} ${before >= 0.45 ? 'PASS' : 'FAIL'}'
      '   with edit distance: ${_pct(after)} ${after >= 0.45 ? 'PASS' : 'FAIL'}',
    );
  }

  print('\n== 3. Search over the sample deck ==');
  final List<Flashcard> cards = sampleDeck();
  for (final String query in <String>[
    'colision',
    'binery tree',
    'quee',
    'stack',
  ]) {
    final List<String> before = cards
        .where(
          (Flashcard c) => '${c.front} ${c.back}'.toLowerCase().contains(
            query.toLowerCase(),
          ),
        )
        .map((Flashcard c) => c.id)
        .toList();
    final List<({String id, double score})> after =
        <({String id, double score})>[
          for (final Flashcard c in cards)
            if (FuzzySearch.score(query, SearchDocument('${c.front} ${c.back}'))
                case final double score)
              (id: c.id, score: score),
        ]..sort((x, y) => y.score.compareTo(x.score));
    print('  "$query"');
    print(
      '     before (substring): ${before.isEmpty ? 'no results' : before.join(', ')}',
    );
    print(
      '     after  (ranked):    ${after.isEmpty ? 'no results' : after.map((r) => '${r.id} ${r.score.toStringAsFixed(2)}').join(', ')}',
    );
  }
}

void _printTable(String a, String b) {
  final List<List<int>> d = EditDistance.table(a, b);
  String cell(Object v) => v.toString().padLeft(3);
  print('     ${cell('')}${b.split('').map(cell).join()}');
  for (int i = 0; i <= a.length; i++) {
    final String label = i == 0 ? '' : a[i - 1];
    print('  ${cell(label)}${d[i].map(cell).join()}');
  }
}

// Same keyword rule as LocalAiStudyService: lowercase words over 3 letters.
Set<String> _gradingKeywords(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
    .split(RegExp(r'\s+'))
    .where((String w) => w.length > 3)
    .toSet();

String _pct(double v) => '${(v * 100).round()}%'.padLeft(4);

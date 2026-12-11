import 'package:flutter_test/flutter_test.dart';

import 'package:owli/core/algorithms/fuzzy_search.dart';

void main() {
  final SearchDocument note = SearchDocument(
    'Relativity Notes: spacetime curvature and light cones.',
  );

  group('FuzzySearch.score', () {
    test('a phrase that appears as written scores highest', () {
      expect(FuzzySearch.score('light cones', note), FuzzySearch.phraseScore);
      expect(FuzzySearch.score('LIGHT, cones!', note), FuzzySearch.phraseScore);
    });

    test('words found in a different order score as exact words', () {
      expect(
        FuzzySearch.score('cones light', note),
        FuzzySearch.exactWordScore,
      );
    });

    test('a word being typed matches by prefix', () {
      expect(FuzzySearch.score('curv spacet', note), FuzzySearch.prefixScore);
    });

    test('a misspelled word still matches, scored lower', () {
      final double? typo = FuzzySearch.score('relativty', note);
      expect(typo, FuzzySearch.oneTypoScore);
      expect(typo!, lessThan(FuzzySearch.score('relativity', note)!));
    });

    test('long words allow two typos, each costing score', () {
      final SearchDocument doc = SearchDocument('photosynthesis in plants');
      expect(FuzzySearch.score('photosinthesys', doc), closeTo(0.6, 1e-9));
    });

    test('a misspelled word matches the start of a longer word', () {
      final SearchDocument doc = SearchDocument(
        'How chaining resolves collisions',
      );
      expect(
        FuzzySearch.score('colision', doc),
        closeTo(FuzzySearch.oneTypoScore - FuzzySearch.typoPrefixPenalty, 1e-9),
      );
    });

    test('every query word must match', () {
      expect(FuzzySearch.score('light quasar', note), isNull);
      expect(FuzzySearch.score('quantum', note), isNull);
    });

    test('short words get no typo tolerance', () {
      expect(FuzzySearch.score('lite', note), isNull);
    });

    test('blank queries match nothing', () {
      expect(FuzzySearch.score('   ', note), isNull);
      expect(FuzzySearch.score('?!', note), isNull);
    });

    test('keeps letters outside a-z', () {
      final SearchDocument doc = SearchDocument('Señor Niño: kasaysayan');
      expect(FuzzySearch.score('niño', doc), FuzzySearch.phraseScore);
      expect(FuzzySearch.normalize('Señor  NIÑO!'), 'señor niño');
    });
  });
}

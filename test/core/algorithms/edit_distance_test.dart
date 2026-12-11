import 'package:flutter_test/flutter_test.dart';

import 'package:owli/core/algorithms/edit_distance.dart';

void main() {
  group('EditDistance.distance', () {
    test('matches textbook examples', () {
      expect(EditDistance.distance('kitten', 'sitting'), 3);
      expect(EditDistance.distance('flaw', 'lawn'), 2);
      expect(EditDistance.distance('algoritm', 'algorithm'), 1);
      expect(EditDistance.distance('intention', 'execution'), 5);
    });

    test('handles equal and empty strings', () {
      expect(EditDistance.distance('stack', 'stack'), 0);
      expect(EditDistance.distance('', ''), 0);
      expect(EditDistance.distance('', 'abc'), 3);
      expect(EditDistance.distance('abc', ''), 3);
    });

    test('is symmetric', () {
      expect(
        EditDistance.distance('sunday', 'saturday'),
        EditDistance.distance('saturday', 'sunday'),
      );
    });

    test('counts a swap of neighbours as two edits', () {
      expect(EditDistance.distance('teh', 'the'), 2);
    });

    test(
      'with max, returns max + 1 once the distance is known to be larger',
      () {
        expect(EditDistance.distance('kitten', 'sitting', max: 1), 2);
        expect(EditDistance.distance('kitten', 'sitting', max: 3), 3);
        expect(EditDistance.distance('a', 'abcdef', max: 2), 3);
        expect(EditDistance.distance('', 'abcdef', max: 2), 3);
        expect(
          () => EditDistance.distance('a', 'b', max: -1),
          throwsArgumentError,
        );
      },
    );

    test('agrees with the full table on many pairs', () {
      const List<String> words = <String>[
        '',
        'a',
        'ab',
        'stack',
        'stick',
        'queue',
        'queues',
        'tree',
        'free',
        'binary',
        'binery',
        'algorithm',
        'logarithm',
        'photosynthesis',
      ];
      for (final String a in words) {
        for (final String b in words) {
          final List<List<int>> table = EditDistance.table(a, b);
          final int expected = table[a.length][b.length];
          expect(EditDistance.distance(a, b), expected, reason: '$a / $b');
          for (int max = 0; max <= 3; max++) {
            expect(
              EditDistance.distance(a, b, max: max),
              expected > max ? max + 1 : expected,
              reason: '$a / $b max $max',
            );
          }
        }
      }
    });
  });

  group('EditDistance.prefixDistance', () {
    test('measures distance to the closest start of the text', () {
      expect(EditDistance.prefixDistance('colision', 'collisions'), 1);
      expect(EditDistance.distance('colision', 'collisions'), 2);
      expect(EditDistance.prefixDistance('algo', 'algorithm'), 0);
      expect(EditDistance.prefixDistance('alxo', 'algorithm'), 1);
      expect(EditDistance.prefixDistance('', 'abc'), 0);
      expect(EditDistance.prefixDistance('abc', ''), 3);
    });

    test('is never more than the full distance', () {
      const List<String> words = <String>[
        'a',
        'stack',
        'stacks',
        'queue',
        'colision',
        'collisions',
        'tree',
      ];
      for (final String a in words) {
        for (final String b in words) {
          expect(
            EditDistance.prefixDistance(a, b),
            lessThanOrEqualTo(EditDistance.distance(a, b)),
            reason: '$a / $b',
          );
        }
      }
    });

    test('with max, returns max + 1 when the distance is larger', () {
      expect(EditDistance.prefixDistance('xyz', 'abcdef', max: 1), 2);
      expect(EditDistance.prefixDistance('colision', 'collisions', max: 1), 1);
    });
  });

  group('EditDistance.table', () {
    test('has the base row and column and the answer in the corner', () {
      final List<List<int>> table = EditDistance.table('cat', 'cut');

      expect(table.length, 4);
      expect(table.first, <int>[0, 1, 2, 3]);
      expect(table.map((List<int> row) => row.first), <int>[0, 1, 2, 3]);
      expect(table[3][3], 1);
    });
  });

  group('EditDistance.isTypoOf', () {
    test('accepts one typo in medium words and two in long words', () {
      expect(EditDistance.isTypoOf('algoritm', 'algorithm'), isTrue);
      expect(EditDistance.isTypoOf('binery', 'binary'), isTrue);
      expect(EditDistance.isTypoOf('photosynthesys', 'photosynthesis'), isTrue);
      expect(EditDistance.isTypoOf('fotosinthesis', 'photosynthesis'), isFalse);
      expect(EditDistance.isTypoOf('photsynthesys', 'photosynthesis'), isTrue);
    });

    test('rejects typos in short words', () {
      expect(EditDistance.isTypoOf('tree', 'free'), isFalse);
      expect(EditDistance.isTypoOf('node', 'nodes'), isFalse);
    });

    test('requires the same first letter', () {
      expect(EditDistance.isTypoOf('queue', 'aueue'), isFalse);
    });

    test('rejects words that are too far apart', () {
      expect(EditDistance.isTypoOf('algorithm', 'logarithm'), isFalse);
      expect(EditDistance.isTypoOf('binary', 'bucket'), isFalse);
    });

    test('accepts identical words of any length', () {
      expect(EditDistance.isTypoOf('io', 'io'), isTrue);
    });
  });

  group('EditDistance.allowedEdits', () {
    test('grows with word length', () {
      expect(EditDistance.allowedEdits(4), 0);
      expect(EditDistance.allowedEdits(5), 1);
      expect(EditDistance.allowedEdits(8), 1);
      expect(EditDistance.allowedEdits(9), 2);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:owli/features/flashcards/domain/models/flashcard.dart';
import 'package:owli/features/flashcards/domain/services/concept_graph.dart';

Flashcard _card(String id, String front, String back) {
  final DateTime t = DateTime.utc(2026, 12, 1);
  return Flashcard(
    id: id,
    deckId: 'deck',
    front: front,
    back: back,
    createdAt: t,
    updatedAt: t,
  );
}

/// Two topics (stacks, trees) plus one card unrelated to both.
List<Flashcard> _deck() => <Flashcard>[
  _card(
    's1',
    'What is a stack?',
    'A LIFO collection; push and pop at the top.',
  ),
  _card('s2', 'What does push do on a stack?', 'Adds an element to the top.'),
  _card('s3', 'What does pop do on a stack?', 'Removes the top element.'),
  _card(
    't1',
    'What is a binary tree?',
    'A tree where each node has two children.',
  ),
  _card(
    't2',
    'Height of a balanced binary tree?',
    'O(log n) for n nodes in the tree.',
  ),
  _card('x1', 'Who wrote Hamlet?', 'William Shakespeare.'),
];

List<String> _ids(Iterable<RelatedCard> cards) =>
    cards.map((RelatedCard c) => c.card.id).toList();

void main() {
  group('extractKeywords', () {
    test('lowercases, drops stop words, short and numeric tokens', () {
      expect(
        ConceptGraph.extractKeywords('What is THE Stack of 42 plates?'),
        <String>{'stack', 'plate'},
      );
    });

    test('strips plural endings so singular and plural match', () {
      expect(ConceptGraph.extractKeywords('stacks queues'), <String>{
        'stack',
        'queue',
      });
      expect(ConceptGraph.extractKeywords('binary trees'), <String>{
        'binary',
        'tree',
      });
      expect(ConceptGraph.extractKeywords('libraries'), <String>{'library'});
      expect(ConceptGraph.extractKeywords('hashes'), <String>{'hash'});
    });

    test('keeps words that only look plural', () {
      expect(ConceptGraph.extractKeywords('class status analysis'), <String>{
        'class',
        'status',
        'analysis',
      });
    });
  });

  group('build', () {
    test('links cards that share enough keywords, in both directions', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());

      final List<String> s1Links = graph
          .linksOf('s1')
          .map((ConceptLink l) => l.targetCardId)
          .toList();
      expect(s1Links, containsAll(<String>['s2', 's3']));
      expect(
        graph.linksOf('s2').map((ConceptLink l) => l.targetCardId),
        contains('s1'),
      );
      expect(graph.linksOf('s1').first.sharedKeywords, contains('stack'));
    });

    test('does not link unrelated cards', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());

      expect(graph.linksOf('x1'), isEmpty);
      expect(
        graph.linksOf('s1').map((ConceptLink l) => l.targetCardId),
        isNot(contains('t1')),
      );
    });

    test('one shared word is not enough by default', () {
      final ConceptGraph graph = ConceptGraph.build(<Flashcard>[
        _card('a', 'Pop', 'Removes the top element of a stack.'),
        _card('b', 'Dequeue', 'Removes the front element of a queue.'),
      ]);

      // They share "removes" and "element" -> 2 keywords -> linked.
      expect(graph.edgeCount, 1);

      final ConceptGraph strict = ConceptGraph.build(<Flashcard>[
        _card('a', 'Pop', 'Removes the top of a stack.'),
        _card('b', 'Dequeue', 'Removes the front of a queue.'),
      ]);
      // Only "remove" is shared -> no edge.
      expect(strict.edgeCount, 0);
    });

    test('ignores keywords that appear on most cards', () {
      final List<Flashcard> cards = <Flashcard>[
        for (int i = 0; i < 10; i++)
          _card('c$i', 'Biology question $i', 'Biology answer about cells$i.'),
      ];
      final ConceptGraph graph = ConceptGraph.build(cards);

      expect(graph.keywordsOf('c0'), isNot(contains('biology')));
      expect(graph.edgeCount, 0);
    });

    test('merges a misspelled keyword into its correct spelling', () {
      final List<Flashcard> cards = <Flashcard>[
        _card('a', 'What is an algorithm?', 'A finite sequence of steps.'),
        _card(
          'b',
          'Algoritm complexity',
          'Counts the steps an algoritm takes.',
        ),
      ];

      // Without merging they share only "step", which is not enough.
      expect(ConceptGraph.build(cards, mergeTypos: false).edgeCount, 0);

      final ConceptGraph graph = ConceptGraph.build(cards);
      expect(graph.keywordAliases, <String, String>{'algoritm': 'algorithm'});
      expect(graph.keywordsOf('b'), contains('algorithm'));
      expect(graph.edgeCount, 1);
      expect(graph.linksOf('a').single.sharedKeywords, <String>{
        'algorithm',
        'step',
      });
    });

    test('the more common spelling wins', () {
      final Map<String, String> aliases = ConceptGraph.typoAliases(
        <Set<String>>[
          <String>{'binery'},
          <String>{'binary'},
          <String>{'binary'},
        ],
      );
      expect(aliases, <String, String>{'binery': 'binary'});
    });

    test('handles empty input and duplicate card ids', () {
      expect(ConceptGraph.build(const <Flashcard>[]).nodeCount, 0);

      final Flashcard card = _deck().first;
      final ConceptGraph graph = ConceptGraph.build(<Flashcard>[card, card]);
      expect(graph.nodeCount, 1);
      expect(graph.edgeCount, 0);
    });
  });

  group('relatedTo (BFS)', () {
    test('returns seeds first, then cards in order of distance', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());
      final List<RelatedCard> result = graph.relatedTo(<String>['s2']);

      expect(result.first.card.id, 's2');
      expect(result.first.isSeed, isTrue);
      expect(result.first.viaCardId, isNull);

      final List<int> depths = result.map((RelatedCard c) => c.depth).toList();
      final List<int> sorted = List<int>.of(depths)..sort();
      expect(depths, sorted);

      expect(_ids(result), containsAll(<String>['s1', 's3']));
      expect(_ids(result), isNot(contains('t1')));
      expect(_ids(result), isNot(contains('x1')));
    });

    test('records the card each result was reached from', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());
      final RelatedCard s1 = graph
          .relatedTo(<String>['s2'])
          .firstWhere((RelatedCard c) => c.card.id == 's1');

      expect(s1.depth, 1);
      expect(s1.viaCardId, 's2');
    });

    test('finds a card two hops away but not with maxDepth 1', () {
      // a - b share {alpha, beta}; b - c share {gamma, delta}; a and c share
      // nothing, so c is only reachable through b.
      final ConceptGraph graph = ConceptGraph.build(<Flashcard>[
        _card('a', 'alpha beta', 'epsilon'),
        _card('b', 'alpha beta', 'gamma delta'),
        _card('c', 'gamma delta', 'zeta'),
      ]);

      final List<RelatedCard> deep = graph.relatedTo(<String>['a']);
      expect(_ids(deep), <String>['a', 'b', 'c']);
      expect(deep.last.depth, 2);
      expect(deep.last.viaCardId, 'b');

      expect(_ids(graph.relatedTo(<String>['a'], maxDepth: 1)), <String>[
        'a',
        'b',
      ]);
    });

    test('multi-source: each card appears once, at its shortest distance', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());
      final List<RelatedCard> result = graph.relatedTo(<String>[
        's1',
        't1',
        's1',
      ]);

      expect(_ids(result).toSet().length, result.length);
      expect(result.take(2).every((RelatedCard c) => c.isSeed), isTrue);
      expect(_ids(result), containsAll(<String>['s2', 's3', 't2']));
    });

    test('respects limit and ignores unknown seeds', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());

      expect(graph.relatedTo(<String>['s1'], limit: 2), hasLength(2));
      expect(graph.relatedTo(<String>['missing']), isEmpty);
      expect(
        () => graph.relatedTo(<String>['s1'], limit: 0),
        throwsArgumentError,
      );
      expect(
        () => graph.relatedTo(<String>['s1'], maxDepth: -1),
        throwsArgumentError,
      );
    });
  });

  group('topicClusters (DFS)', () {
    test('splits cards into connected components, largest first', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());
      final List<TopicCluster> topics = graph.topicClusters();

      expect(topics.map((TopicCluster t) => t.cardIds).toList(), <Set<String>>[
        <String>{'s1', 's2', 's3'},
        <String>{'t1', 't2'},
        <String>{'x1'},
      ]);
    });

    test('every card belongs to exactly one topic', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());
      final List<String> all = graph
          .topicClusters()
          .expand((TopicCluster t) => t.cards.map((Flashcard c) => c.id))
          .toList();

      expect(all.length, graph.nodeCount);
      expect(all.toSet().length, graph.nodeCount);
    });

    test('labels a topic with its most common keywords', () {
      final ConceptGraph graph = ConceptGraph.build(_deck());
      final TopicCluster stacks = graph.topicClusters().first;

      expect(stacks.label.first, 'stack');
      expect(stacks.label.length, lessThanOrEqualTo(3));
    });
  });
}

// Command-line demo: printing is its output, and relative imports keep it
// runnable with plain `dart` (no Flutter SDK).
// ignore_for_file: avoid_print, avoid_relative_lib_imports

// Prints the concept graph, BFS remediation queue and DFS topic clusters for a
// sample deck, so the algorithm can be inspected without running the app.
//
//   dart tools/concept_graph/concept_graph_demo.dart            # text report
//   dart tools/concept_graph/concept_graph_demo.dart --mermaid  # graph diagram
//
// Plain Dart only: no Flutter SDK needed.

import 'dart:io';

import '../../lib/features/flashcards/domain/models/flashcard.dart';
import '../../lib/features/flashcards/domain/services/concept_graph.dart';
import 'sample_deck.dart';

void main(List<String> args) {
  final List<Flashcard> cards = sampleDeck();
  final ConceptGraph graph = ConceptGraph.build(cards);

  if (args.contains('--mermaid')) {
    stdout.write(_mermaid(graph));
    return;
  }

  final Stopwatch watch = Stopwatch()..start();
  ConceptGraph.build(cards);
  watch.stop();

  print('== Concept graph: "$sampleDeckTitle" ==');
  print('Cards (nodes): ${graph.nodeCount}');
  print('Links (edges): ${graph.edgeCount}');
  print('Build time:    ${watch.elapsedMicroseconds} µs');
  print(
    'Typo merges:   ${graph.keywordAliases.isEmpty ? 'none' : graph.keywordAliases.entries.map((MapEntry<String, String> e) => '${e.key} -> ${e.value}').join(', ')}\n',
  );

  print('-- Keywords and links per card --');
  for (final Flashcard card in cards) {
    print('${card.id}  ${card.front}');
    print(
      '      keywords: ${(graph.keywordsOf(card.id).toList()..sort()).join(', ')}',
    );
    for (final ConceptLink link in graph.linksOf(card.id)) {
      print(
        '      -> ${link.targetCardId}  '
        'jaccard ${link.similarity.toStringAsFixed(2)}  '
        'shared {${(link.sharedKeywords.toList()..sort()).join(', ')}}',
      );
    }
  }

  print('\n-- BFS: learner marked these cards "Still learning" --');
  for (final String id in sampleMissedCardIds) {
    print(
      '  missed  $id  ${graph.cards.firstWhere((Flashcard c) => c.id == id).front}',
    );
  }
  final List<RelatedCard> queue = graph.relatedTo(
    sampleMissedCardIds,
    maxDepth: 2,
    limit: 10,
  );
  print('\nRemediation queue (limit 10, depth <= 2):');
  for (int i = 0; i < queue.length; i++) {
    final RelatedCard item = queue[i];
    final String via = item.viaCardId == null
        ? 'seed'
        : 'via ${item.viaCardId}';
    print(
      '  ${(i + 1).toString().padLeft(2)}. depth ${item.depth}  '
      '${item.card.id}  ${via.padRight(10)}  ${item.card.front}',
    );
  }

  print('\n-- DFS: topic clusters (connected components) --');
  for (final TopicCluster topic in graph.topicClusters()) {
    print(
      '  [${topic.label.join(' / ')}]  ${topic.cards.length} card(s): '
      '${topic.cards.map((Flashcard c) => c.id).join(', ')}',
    );
  }
}

String _mermaid(ConceptGraph graph) {
  final StringBuffer out = StringBuffer('graph LR\n');
  final Map<String, int> topicOf = <String, int>{};
  final List<TopicCluster> topics = graph.topicClusters();
  for (int t = 0; t < topics.length; t++) {
    for (final Flashcard card in topics[t].cards) {
      topicOf[card.id] = t;
    }
  }
  for (int t = 0; t < topics.length; t++) {
    out.writeln('  subgraph T$t["${topics[t].label.join(' / ')}"]');
    for (final Flashcard card in topics[t].cards) {
      final String label = card.front.replaceAll('"', "'");
      out.writeln('    ${card.id}["${card.id}: $label"]');
    }
    out.writeln('  end');
  }
  final Set<String> written = <String>{};
  for (final Flashcard card in graph.cards) {
    for (final ConceptLink link in graph.linksOf(card.id)) {
      final String key = ([card.id, link.targetCardId]..sort()).join('|');
      if (!written.add(key)) continue;
      out.writeln(
        '  ${card.id} ---|${link.sharedKeywords.first}| ${link.targetCardId}',
      );
    }
  }
  return out.toString();
}

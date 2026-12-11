import 'dart:collection';

import '../../../../core/algorithms/edit_distance.dart';
import '../models/flashcard.dart';

/// An undirected edge between two flashcards that share key terms.
class ConceptLink {
  const ConceptLink({
    required this.targetCardId,
    required this.sharedKeywords,
    required this.similarity,
  });

  /// The card on the other end of the edge.
  final String targetCardId;

  /// Keywords found on both cards (the reason the edge exists).
  final Set<String> sharedKeywords;

  /// Jaccard similarity of the two cards' keyword sets, from 0 to 1.
  final double similarity;
}

/// A card reached by [ConceptGraph.relatedTo].
class RelatedCard {
  const RelatedCard({required this.card, required this.depth, this.viaCardId});

  final Flashcard card;

  /// BFS distance from the nearest seed card. 0 means the card is a seed.
  final int depth;

  /// The card BFS reached this one from (its parent in the BFS tree).
  /// Null for seeds.
  final String? viaCardId;

  bool get isSeed => depth == 0;
}

/// A connected component of the graph: cards linked by shared key terms.
class TopicCluster {
  const TopicCluster({required this.cards, required this.label});

  final List<Flashcard> cards;

  /// The most frequent keywords in the cluster, most frequent first.
  final List<String> label;

  Set<String> get cardIds => cards.map((Flashcard card) => card.id).toSet();
}

/// A graph of flashcards where an edge means "these two cards test related
/// concepts", decided by the key terms they share.
///
/// * [relatedTo] runs a multi-source **breadth-first search** from cards the
///   learner missed and returns the closest related cards first.
/// * [topicClusters] runs a **depth-first search** to split the cards into
///   connected components, which act as automatically detected topics.
///
/// Building the graph uses no machine learning: keywords come from
/// tokenizing, stop-word removal and light suffix stripping, and two cards are
/// linked when their keyword sets overlap enough (Jaccard similarity).
/// Misspelled keywords are merged with their correct spelling using
/// Levenshtein edit distance (see [EditDistance]).
class ConceptGraph {
  ConceptGraph._(
    this._cardsById,
    this._order,
    this._keywords,
    this._links,
    this.keywordAliases,
  );

  /// Builds the graph from [cards].
  ///
  /// Two cards are linked when they share at least [minSharedKeywords]
  /// keywords and their Jaccard similarity is at least [minSimilarity].
  ///
  /// A keyword that appears on more than [maxKeywordShare] of the cards (for
  /// example the subject name repeated on every card) says nothing about how
  /// cards differ, so it is ignored when linking. This rule only applies once
  /// there are at least [minCardsForKeywordShare] cards.
  ///
  /// When [mergeTypos] is true, keywords that are a typo of a more common
  /// keyword ("algoritm" vs "algorithm") are counted as that keyword.
  factory ConceptGraph.build(
    Iterable<Flashcard> cards, {
    int minSharedKeywords = 2,
    double minSimilarity = 0.1,
    double maxKeywordShare = 0.4,
    int minCardsForKeywordShare = 10,
    bool mergeTypos = true,
  }) {
    final Map<String, Flashcard> cardsById = <String, Flashcard>{};
    for (final Flashcard card in cards) {
      cardsById.putIfAbsent(card.id, () => card);
    }
    final List<String> order = cardsById.keys.toList(growable: false);
    final int n = order.length;

    // 1. Keywords per card.
    Map<String, Set<String>> allKeywords = <String, Set<String>>{
      for (final String id in order)
        id: extractKeywords('${cardsById[id]!.front} ${cardsById[id]!.back}'),
    };

    // 1b. Merge spelling variants so a typo does not break a link.
    final Map<String, String> aliases = mergeTypos
        ? typoAliases(allKeywords.values)
        : const <String, String>{};
    if (aliases.isNotEmpty) {
      allKeywords = <String, Set<String>>{
        for (final String id in order)
          id: allKeywords[id]!
              .map((String keyword) => aliases[keyword] ?? keyword)
              .toSet(),
      };
    }

    // 2. Inverted index: keyword -> cards containing it.
    final Map<String, List<String>> index = <String, List<String>>{};
    for (final String id in order) {
      for (final String keyword in allKeywords[id]!) {
        index.putIfAbsent(keyword, () => <String>[]).add(id);
      }
    }

    // 3. Drop keywords that appear on too many cards to be informative.
    if (n >= minCardsForKeywordShare) {
      final int maxCards = (n * maxKeywordShare).floor();
      index.removeWhere((String _, List<String> ids) => ids.length > maxCards);
    }
    final Map<String, Set<String>> keywords = <String, Set<String>>{
      for (final String id in order)
        id: allKeywords[id]!.where(index.containsKey).toSet(),
    };

    // 4. Count shared keywords only for pairs that appear together in the
    //    index, instead of comparing every pair of cards.
    final Map<String, Map<String, Set<String>>> shared =
        <String, Map<String, Set<String>>>{};
    for (final MapEntry<String, List<String>> entry in index.entries) {
      final List<String> ids = entry.value;
      for (int i = 0; i < ids.length; i++) {
        for (int j = i + 1; j < ids.length; j++) {
          shared
              .putIfAbsent(ids[i], () => <String, Set<String>>{})
              .putIfAbsent(ids[j], () => <String>{})
              .add(entry.key);
        }
      }
    }

    // 5. Keep a pair as an edge when the overlap is strong enough.
    final Map<String, List<ConceptLink>> links = <String, List<ConceptLink>>{
      for (final String id in order) id: <ConceptLink>[],
    };
    shared.forEach((String a, Map<String, Set<String>> partners) {
      partners.forEach((String b, Set<String> common) {
        final int union =
            keywords[a]!.length + keywords[b]!.length - common.length;
        final double similarity = union == 0 ? 0 : common.length / union;
        if (common.length < minSharedKeywords || similarity < minSimilarity) {
          return;
        }
        final Set<String> frozen = Set<String>.unmodifiable(common);
        links[a]!.add(
          ConceptLink(
            targetCardId: b,
            sharedKeywords: frozen,
            similarity: similarity,
          ),
        );
        links[b]!.add(
          ConceptLink(
            targetCardId: a,
            sharedKeywords: frozen,
            similarity: similarity,
          ),
        );
      });
    });

    // Strongest links first so BFS visits the closest concepts first. Ties are
    // broken by card order so results are deterministic.
    final Map<String, int> position = <String, int>{
      for (int i = 0; i < n; i++) order[i]: i,
    };
    for (final List<ConceptLink> list in links.values) {
      list.sort((ConceptLink x, ConceptLink y) {
        final int bySimilarity = y.similarity.compareTo(x.similarity);
        return bySimilarity != 0
            ? bySimilarity
            : position[x.targetCardId]!.compareTo(position[y.targetCardId]!);
      });
    }

    return ConceptGraph._(
      cardsById,
      order,
      keywords,
      links,
      Map<String, String>.unmodifiable(aliases),
    );
  }

  /// Maps each misspelled keyword to the spelling it was merged into.
  ///
  /// Keywords are visited from most to least frequent (ties alphabetical).
  /// Each one either becomes a canonical spelling or, if it is a typo of an
  /// existing canonical spelling ([EditDistance.isTypoOf]), an alias of it.
  /// So the more common spelling wins. Runs in O(K^2 * L^2) for K distinct
  /// keywords of length L, which is small for a deck.
  static Map<String, String> typoAliases(Iterable<Set<String>> keywordSets) {
    final Map<String, int> frequency = <String, int>{};
    for (final Set<String> set in keywordSets) {
      for (final String keyword in set) {
        frequency[keyword] = (frequency[keyword] ?? 0) + 1;
      }
    }
    final List<String> byFrequency = frequency.keys.toList()
      ..sort((String a, String b) {
        final int byCount = frequency[b]!.compareTo(frequency[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    final List<String> canonical = <String>[];
    final Map<String, String> aliases = <String, String>{};
    for (final String keyword in byFrequency) {
      String? match;
      for (final String candidate in canonical) {
        if (EditDistance.isTypoOf(keyword, candidate)) {
          match = candidate;
          break;
        }
      }
      if (match == null) {
        canonical.add(keyword);
      } else {
        aliases[keyword] = match;
      }
    }
    return aliases;
  }

  final Map<String, Flashcard> _cardsById;
  final List<String> _order;
  final Map<String, Set<String>> _keywords;
  final Map<String, List<ConceptLink>> _links;

  /// Misspelled keywords and the spelling each was merged into.
  final Map<String, String> keywordAliases;

  int get nodeCount => _order.length;

  int get edgeCount =>
      _links.values.fold<int>(
        0,
        (int sum, List<ConceptLink> l) => sum + l.length,
      ) ~/
      2;

  List<Flashcard> get cards =>
      List<Flashcard>.unmodifiable(_order.map((String id) => _cardsById[id]!));

  bool contains(String cardId) => _cardsById.containsKey(cardId);

  /// The keywords used to link [cardId].
  Set<String> keywordsOf(String cardId) =>
      Set<String>.unmodifiable(_keywords[cardId] ?? const <String>{});

  /// The edges of [cardId], strongest first.
  List<ConceptLink> linksOf(String cardId) =>
      List<ConceptLink>.unmodifiable(_links[cardId] ?? const <ConceptLink>[]);

  /// Multi-source breadth-first search from [seedCardIds].
  ///
  /// Returns the seeds (depth 0), then every card one edge away (depth 1),
  /// then two edges away, up to [maxDepth]. Each card appears once, at its
  /// shortest distance from any seed. Stops after [limit] cards when given.
  ///
  /// Runs in O(V + E) time for the part of the graph within [maxDepth].
  List<RelatedCard> relatedTo(
    Iterable<String> seedCardIds, {
    int maxDepth = 2,
    int? limit,
  }) {
    if (maxDepth < 0) {
      throw ArgumentError.value(maxDepth, 'maxDepth', 'must not be negative');
    }
    if (limit != null && limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'must be at least 1');
    }

    final List<RelatedCard> result = <RelatedCard>[];
    final Set<String> visited = <String>{};
    final Queue<RelatedCard> queue = Queue<RelatedCard>();

    for (final String id in seedCardIds) {
      if (_cardsById.containsKey(id) && visited.add(id)) {
        queue.add(RelatedCard(card: _cardsById[id]!, depth: 0));
      }
    }

    while (queue.isNotEmpty) {
      final RelatedCard current = queue.removeFirst();
      result.add(current);
      if (limit != null && result.length >= limit) break;
      if (current.depth == maxDepth) continue;

      for (final ConceptLink link in _links[current.card.id]!) {
        if (visited.add(link.targetCardId)) {
          queue.add(
            RelatedCard(
              card: _cardsById[link.targetCardId]!,
              depth: current.depth + 1,
              viaCardId: current.card.id,
            ),
          );
        }
      }
    }

    return List<RelatedCard>.unmodifiable(result);
  }

  /// Splits the graph into connected components using an iterative
  /// depth-first search. Each component is one topic.
  ///
  /// Largest topics come first. Cards with no links form one-card topics.
  /// Runs in O(V + E) time.
  List<TopicCluster> topicClusters({int labelSize = 3}) {
    final Set<String> visited = <String>{};
    final List<TopicCluster> clusters = <TopicCluster>[];

    for (final String start in _order) {
      if (visited.contains(start)) continue;

      final List<String> component = <String>[];
      final List<String> stack = <String>[start];
      visited.add(start);

      while (stack.isNotEmpty) {
        final String id = stack.removeLast();
        component.add(id);
        for (final ConceptLink link in _links[id]!) {
          if (visited.add(link.targetCardId)) {
            stack.add(link.targetCardId);
          }
        }
      }

      // Keep the cards in their original order inside the topic.
      final Set<String> members = component.toSet();
      final List<Flashcard> ordered = _order
          .where(members.contains)
          .map((String id) => _cardsById[id]!)
          .toList(growable: false);

      clusters.add(
        TopicCluster(
          cards: List<Flashcard>.unmodifiable(ordered),
          label: List<String>.unmodifiable(_labelFor(ordered, labelSize)),
        ),
      );
    }

    // Largest first; ties keep the order in which topics were found.
    final List<int> byPosition =
        List<int>.generate(clusters.length, (int i) => i)..sort((int a, int b) {
          final int bySize = clusters[b].cards.length.compareTo(
            clusters[a].cards.length,
          );
          return bySize != 0 ? bySize : a.compareTo(b);
        });
    final List<TopicCluster> sorted = byPosition
        .map((int i) => clusters[i])
        .toList(growable: false);
    return List<TopicCluster>.unmodifiable(sorted);
  }

  List<String> _labelFor(List<Flashcard> cards, int size) {
    final Map<String, int> counts = <String, int>{};
    for (final Flashcard card in cards) {
      for (final String keyword in _keywords[card.id]!) {
        counts[keyword] = (counts[keyword] ?? 0) + 1;
      }
    }
    final List<String> ranked = counts.keys.toList()
      ..sort((String a, String b) {
        final int byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return ranked.take(size).toList();
  }

  /// Turns flashcard text into a set of normalized keywords.
  ///
  /// Lowercases, splits on anything that is not a letter or digit, removes
  /// stop words and very short or numeric tokens, then strips common plural
  /// endings so "stacks" and "stack" match.
  static Set<String> extractKeywords(String text) {
    final Set<String> result = <String>{};
    for (final String raw in text.toLowerCase().split(RegExp(r'[^a-z0-9]+'))) {
      if (raw.length < 3 || _stopWords.contains(raw)) continue;
      if (RegExp(r'^\d+$').hasMatch(raw)) continue;
      final String word = _stripPlural(raw);
      if (word.length < 3 || _stopWords.contains(word)) continue;
      result.add(word);
    }
    return result;
  }

  static String _stripPlural(String word) {
    if (word.length > 4 && word.endsWith('ies')) {
      return '${word.substring(0, word.length - 3)}y';
    }
    if (word.length > 4 &&
        word.endsWith('es') &&
        RegExp(r'(sh|ch|x|ss|z)es$').hasMatch(word)) {
      return word.substring(0, word.length - 2);
    }
    if (word.length > 3 &&
        word.endsWith('s') &&
        !word.endsWith('ss') &&
        !word.endsWith('us') &&
        !word.endsWith('is')) {
      return word.substring(0, word.length - 1);
    }
    return word;
  }

  // dart format off
  static const Set<String> _stopWords = <String>{
    // Common English function words.
    'a', 'about', 'above', 'always', 'never', 'usually', 'sometimes', 'perhaps',
    'after', 'again', 'against', 'all', 'also', 'am', 'an', 'and', 'any', 'are',
    'as', 'at', 'be', 'because', 'been', 'before', 'being', 'below', 'between',
    'both', 'but', 'by', 'can', 'could', 'did', 'do', 'does', 'doing', 'done',
    'down', 'during', 'each', 'either', 'else', 'etc', 'ever', 'every', 'few',
    'for', 'from', 'further', 'get', 'gets', 'had', 'has', 'have', 'having',
    'he', 'her', 'here', 'hers', 'him', 'his', 'how', 'however', 'into', 'its',
    'itself', 'just', 'like', 'made', 'make', 'makes', 'many', 'may', 'might',
    'more', 'most', 'much', 'must', 'nor', 'not', 'now', 'off', 'often', 'once',
    'one', 'only', 'onto', 'other', 'our', 'ours', 'out', 'over', 'own', 'same',
    'she', 'should', 'since', 'some', 'such', 'than', 'that', 'the', 'their',
    'theirs', 'them', 'then', 'there', 'these', 'they', 'this', 'those',
    'through', 'thus', 'too', 'under', 'until', 'upon', 'use', 'used', 'uses',
    'using', 'very', 'was', 'way', 'were', 'what', 'when', 'where', 'whether',
    'which', 'while', 'who', 'whom', 'whose', 'why', 'will', 'with', 'within',
    'without', 'would', 'yet', 'you', 'your', 'yours',
    // Words common in flashcard prompts that say nothing about the topic.
    'answer', 'called', 'define', 'definition', 'describe', 'difference',
    'example', 'explain', 'give', 'known', 'mean', 'meaning', 'means', 'name',
    'purpose', 'refer', 'refers', 'role', 'term', 'true', 'false', 'two',
    'three', 'main', 'kind',
  };
  // dart format on
}

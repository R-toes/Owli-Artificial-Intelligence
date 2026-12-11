import 'edit_distance.dart';

/// Text prepared once for repeated searching: normalized and split into a
/// set of unique words.
class SearchDocument {
  factory SearchDocument(String text) {
    final String normalized = FuzzySearch.normalize(text);
    return SearchDocument._(
      normalized,
      normalized.isEmpty ? <String>{} : normalized.split(' ').toSet(),
    );
  }

  const SearchDocument._(this.normalized, this.words);

  final String normalized;
  final Set<String> words;
}

/// Typo-tolerant search scoring built on [EditDistance].
///
/// Each query word is scored by its best match in the document:
/// * exact word: [exactWordScore]
/// * a word that starts with it (still typing): [prefixScore]
/// * a typo within [EditDistance.allowedEdits]: [oneTypoScore], minus
///   [perExtraTypoPenalty] for each edit after the first
/// * a typo of the start of a longer word ("colision" in "collisions"), using
///   [EditDistance.prefixDistance]: as a typo, minus [typoPrefixPenalty]
///
/// If the whole query appears in the document as written, the document gets
/// [phraseScore] instead.
///
/// Every query word must match something, otherwise the document is not a
/// result. The document's score is the average over the query words.
class FuzzySearch {
  const FuzzySearch._();

  static const double phraseScore = 1.0;
  static const double exactWordScore = 0.95;
  static const double prefixScore = 0.85;
  static const double oneTypoScore = 0.75;
  static const double perExtraTypoPenalty = 0.15;
  static const double typoPrefixPenalty = 0.05;

  /// Lowercases and replaces everything but letters and digits (in any
  /// script) with single spaces.
  static String normalize(String text) =>
      text.toLowerCase().replaceAll(_separators, ' ').trim();

  static final RegExp _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  /// How well [query] matches [document], from 0 (exclusive) to 1, or null
  /// when it does not match.
  static double? score(String query, SearchDocument document) {
    final String q = normalize(query);
    if (q.isEmpty) return null;
    if (document.normalized.contains(q)) return phraseScore;

    final List<String> terms = q.split(' ');
    double total = 0;
    for (final String term in terms) {
      final double best = _bestWordScore(term, document.words);
      if (best == 0) return null;
      total += best;
    }
    return total / terms.length;
  }

  static double _bestWordScore(String term, Set<String> words) {
    if (words.contains(term)) return exactWordScore;

    final int maxEdits = EditDistance.allowedEdits(term.length);
    double best = 0;
    for (final String word in words) {
      if (term.length >= 2 && word.startsWith(term)) return prefixScore;
      if (maxEdits == 0 || best >= oneTypoScore) continue;
      if (word.codeUnitAt(0) != term.codeUnitAt(0)) continue;

      // The whole word first, then the start of a longer word.
      int edits = EditDistance.isTypoOf(term, word)
          ? EditDistance.distance(term, word, max: maxEdits)
          : maxEdits + 1;
      double penalty = 0;
      if (edits > maxEdits && word.length > term.length) {
        edits = EditDistance.prefixDistance(term, word, max: maxEdits);
        penalty = typoPrefixPenalty;
      }
      if (edits > maxEdits) continue;

      final double typoScore =
          oneTypoScore - perExtraTypoPenalty * (edits - 1) - penalty;
      if (typoScore > best) best = typoScore;
    }
    return best;
  }
}

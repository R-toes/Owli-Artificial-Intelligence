import 'dart:math' as math;

/// Levenshtein edit distance and the typo rule built on it.
///
/// The edit distance between two words is the smallest number of
/// single-character insertions, deletions and substitutions that turn one
/// into the other: "algoritm" -> "algorithm" is 1 (insert "h").
class EditDistance {
  const EditDistance._();

  /// Levenshtein distance between [a] and [b], computed with the
  /// Wagner–Fischer dynamic-programming algorithm.
  ///
  /// Only two rows of the table are kept, so it uses O(min(|a|, |b|)) memory
  /// and O(|a| · |b|) time.
  ///
  /// When [max] is given the answer is only needed up to [max]: the search
  /// stops as soon as every cell in a row is above [max] (later rows can only
  /// be larger) and returns `max + 1`.
  static int distance(String a, String b, {int? max}) {
    if (max != null && max < 0) {
      throw ArgumentError.value(max, 'max', 'must not be negative');
    }
    if (a == b) return 0;

    // Keep [b] the shorter word so each row is as short as possible.
    if (a.length < b.length) {
      final String swap = a;
      a = b;
      b = swap;
    }
    int capped(int value) => max != null && value > max ? max + 1 : value;

    if (b.isEmpty) return capped(a.length);
    if (max != null && a.length - b.length > max) return max + 1;

    List<int> previous = List<int>.generate(b.length + 1, (int j) => j);
    List<int> current = List<int>.filled(b.length + 1, 0);

    for (int i = 1; i <= a.length; i++) {
      current[0] = i;
      int rowMin = i;
      final int charA = a.codeUnitAt(i - 1);

      for (int j = 1; j <= b.length; j++) {
        final int cost = charA == b.codeUnitAt(j - 1) ? 0 : 1;
        int best = previous[j - 1] + cost; // match or substitute
        if (previous[j] + 1 < best) best = previous[j] + 1; // delete
        if (current[j - 1] + 1 < best) best = current[j - 1] + 1; // insert
        current[j] = best;
        if (best < rowMin) rowMin = best;
      }

      if (max != null && rowMin > max) return max + 1;

      final List<int> swap = previous;
      previous = current;
      current = swap;
    }

    return capped(previous[b.length]);
  }

  /// The smallest edit distance between [query] and any prefix of [text]:
  /// how far [query] is from the start of [text]. "colision" is 1 away from
  /// "collisions" (the prefix "collision"), although the full words are 2
  /// apart. Useful while the user is still typing, and for plurals.
  ///
  /// Same table as [distance] with rows for [query] and columns for [text];
  /// the answer is the smallest value in the last row instead of the
  /// bottom-right cell. O(|query| · |text|) time, O(|text|) memory. [max]
  /// works as in [distance].
  static int prefixDistance(String query, String text, {int? max}) {
    if (max != null && max < 0) {
      throw ArgumentError.value(max, 'max', 'must not be negative');
    }
    int capped(int value) => max != null && value > max ? max + 1 : value;
    if (query.isEmpty) return 0;
    if (text.isEmpty) return capped(query.length);

    List<int> previous = List<int>.generate(text.length + 1, (int j) => j);
    List<int> current = List<int>.filled(text.length + 1, 0);

    for (int i = 1; i <= query.length; i++) {
      current[0] = i;
      int rowMin = i;
      final int charQ = query.codeUnitAt(i - 1);

      for (int j = 1; j <= text.length; j++) {
        final int cost = charQ == text.codeUnitAt(j - 1) ? 0 : 1;
        int best = previous[j - 1] + cost;
        if (previous[j] + 1 < best) best = previous[j] + 1;
        if (current[j - 1] + 1 < best) best = current[j - 1] + 1;
        current[j] = best;
        if (best < rowMin) rowMin = best;
      }

      if (max != null && rowMin > max) return max + 1;

      final List<int> swap = previous;
      previous = current;
      current = swap;
    }

    return capped(previous.reduce(math.min));
  }

  /// The full (|a| + 1) x (|b| + 1) dynamic-programming table, for teaching
  /// and debugging. Cell [i][j] is the distance between the first i
  /// characters of [a] and the first j characters of [b]; the bottom-right
  /// cell is the answer. Use [distance] in app code.
  static List<List<int>> table(String a, String b) {
    final List<List<int>> d = List<List<int>>.generate(
      a.length + 1,
      (int i) => List<int>.filled(b.length + 1, 0),
    );
    for (int i = 0; i <= a.length; i++) {
      d[i][0] = i;
    }
    for (int j = 0; j <= b.length; j++) {
      d[0][j] = j;
    }
    for (int i = 1; i <= a.length; i++) {
      for (int j = 1; j <= b.length; j++) {
        final int cost = a[i - 1] == b[j - 1] ? 0 : 1;
        d[i][j] = math.min(
          d[i - 1][j - 1] + cost,
          math.min(d[i - 1][j] + 1, d[i][j - 1] + 1),
        );
      }
    }
    return d;
  }

  /// How many typos a word of [length] characters may contain and still
  /// count as the same word: none up to 4 characters, 1 up to 8, then 2.
  /// Short words get no tolerance because one edit turns "tree" into "free".
  static int allowedEdits(int length) {
    if (length <= 4) return 0;
    if (length <= 8) return 1;
    return 2;
  }

  /// Whether [a] and [b] are the same word allowing for a typo.
  ///
  /// The words must start with the same letter (typists rarely get the first
  /// letter wrong) and be within [allowedEdits] of the shorter word's length.
  static bool isTypoOf(String a, String b) {
    if (a == b) return true;
    if (a.isEmpty || b.isEmpty || a.codeUnitAt(0) != b.codeUnitAt(0)) {
      return false;
    }
    final int edits = allowedEdits(math.min(a.length, b.length));
    if (edits == 0) return false;
    return distance(a, b, max: edits) <= edits;
  }
}

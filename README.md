<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:6D28D9,50:8B5CF6,100:C4B5FD&height=260&section=header&text=✦%20OWLI%20AI%20✦&fontSize=80&fontColor=FFFFFF&fontAlignY=38&desc=★%20Concept%20Graph%20Search%20and%20Edit%20Distance%20★&descAlignY=58&descSize=17&animation=twinkling" width="100%" />

</div>

<div align="center">

# Owli AI: Concept Graph Search and Edit Distance

### 🦉 Study smarter. Stay focused. Learn better.

**AI Final Project, 4th Year Computer Science**

<br/>

![Flutter](https://img.shields.io/badge/Flutter-Framework-7C3AED?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-Language-8B5CF6?style=for-the-badge&logo=dart&logoColor=white)
![Graph Search](https://img.shields.io/badge/Graph_Search-BFS_%26_DFS-A78BFA?style=for-the-badge)
![Dynamic Programming](https://img.shields.io/badge/Dynamic_Programming-Edit_Distance-C4B5FD?style=for-the-badge)

<br/>

[Team](#1-team-and-contributions) • [Algorithm 1](#3-algorithm-1-concept-graph-with-bfs-and-dfs) • [Algorithm 2](#4-algorithm-2-levenshtein-edit-distance) • [Results](#6-results) • [How to run](#8-how-to-run)

</div>

---

This repository is a fork of **Owli** ([DreiLunar/Owli](https://github.com/DreiLunar/Owli)), a Flutter + Firebase study companion app built by our 3rd-year partner team. Our task was to find classic (non-machine-learning) algorithms that fix real weaknesses in the app, and to integrate them into it.

We implemented two algorithms:

| # | Algorithm | Family | What it improves in Owli |
|---|---|---|---|
| 1 | **Concept graph with Breadth-First Search (BFS) and Depth-First Search (DFS)** | Graph search | After a study session, finds the cards related to the ones you got wrong; groups a deck into topics automatically |
| 2 | **Levenshtein edit distance** (Wagner–Fischer dynamic programming) | Dynamic programming | Typo-tolerant answer grading, typo-tolerant ranked search, and merging misspelled keywords in the concept graph |

The original app documentation is kept in [docs/OWLI_APP_README.md](docs/OWLI_APP_README.md).

---

## Contents

1. [Team and contributions](#1-team-and-contributions)
2. [Problems we found in Owli](#2-problems-we-found-in-owli)
3. [Algorithm 1: Concept graph with BFS and DFS](#3-algorithm-1-concept-graph-with-bfs-and-dfs)
4. [Algorithm 2: Levenshtein edit distance](#4-algorithm-2-levenshtein-edit-distance)
5. [Integration with the app](#5-integration-with-the-app)
6. [Results](#6-results)
7. [Testing](#7-testing)
8. [How to run](#8-how-to-run)
9. [Limitations and future work](#9-limitations-and-future-work)
10. [Files added and changed](#10-files-added-and-changed)
11. [References](#11-references)
12. [Acknowledgments](#12-acknowledgments)

---

## 1. Team and contributions

| Member | Contributions |
|---|---|
| **Calog, Chester King** | Research, testing, documentation |
| **Camba, Ralph Vincet** | Research, testing, documentation |
| **Crisostomo, Erix Steven L.** | Algorithm implementation and app integration, documentation, video presentation |
| **Gonda, Paul Raimiel C.** | Algorithm implementation and app integration, documentation, video presentation |

| Area | Work |
|---|---|
| Algorithm implementation and app integration | Built the concept graph (BFS, DFS) and edit distance, and integrated them into the app |
| Research | Studied the Owli app and its weaknesses; compared candidate algorithms; gathered references |
| Testing | Wrote and ran the tests; checked the features in the app |
| Documentation (all members) | Wrote this README and the results |
| Video presentation | Prepared the script, demo and diagrams, and presented the video |

---

## 2. Problems we found in Owli

We read the full app (the `dev` branch: about 100 Dart files and 6 Kotlin files). Owli has decks, flashcards, a study session where cards are rated "Got it" or "Still learning", an SM-2 spaced-repetition scheduler, Gemini-based AI tools with rule-based offline fallbacks, notes, global search, a Pomodoro timer, and Android extras (floating study bubble, home-screen widget).

The weaknesses our algorithms address:

| Weakness | Where | Fixed by |
|---|---|---|
| Every flashcard is treated as unrelated to the others. When a student misses a card, the app never suggests the related cards they are probably also weak on. | Study session, deck page | Algorithm 1 (BFS) |
| There is no view of which *topics* in a deck are strong or weak; progress is only shown per deck and per subject. | Deck page | Algorithm 1 (DFS) |
| The offline answer grader only counts exact keyword matches, so one spelling mistake ("photosynthesys") makes a correct answer wrong. | `local_ai_study_service.dart` | Algorithm 2 |
| Global search is a plain substring check: one typo returns nothing, and results are not ranked. | `global_search_screen.dart` | Algorithm 2 |

Machine-learning approaches were out of scope for this project, so both solutions use classic algorithms and simple text rules only.

---

## 3. Algorithm 1: Concept graph with BFS and DFS

**Code:** [lib/features/flashcards/domain/services/concept_graph.dart](lib/features/flashcards/domain/services/concept_graph.dart)

### 3.1 Idea

We model a deck as an undirected graph:

- **Nodes** are flashcards.
- **Edges** connect two cards that test related concepts, judged by the key terms they share.

Once the deck is a graph, two classic searches answer two study questions:

- **BFS:** "I got these cards wrong. What else should I review, closest concepts first?"
- **DFS:** "What topics does this deck contain, and how well do I know each one?"

### 3.2 Building the graph

1. **Keyword extraction.** Each card's front and back text is lowercased, split into words, and filtered: stop words ("the", "what", "define"...), numbers and words under 3 letters are removed, and common plural endings are stripped ("stacks" → "stack", "libraries" → "library").
2. **Typo merging.** Keywords that are misspellings of a more common keyword are merged into it using edit distance (Algorithm 2), so "algoritm" counts as "algorithm".
3. **Inverted index.** A map from each keyword to the cards that contain it.
4. **Common-word removal.** In decks of at least 10 cards, a keyword on more than 40% of the cards (for example the subject name) is ignored, because it says nothing about how cards differ.
5. **Edges.** Only pairs of cards that appear together in the index are compared. Two cards are linked when they share **at least 2 keywords** and their **Jaccard similarity** is at least 0.1:

   $$J(A, B) = \frac{|A \cap B|}{|A \cup B|}$$

   where A and B are the two cards' keyword sets. Each card's edges are sorted strongest first, so BFS visits the closest concepts first.

| Parameter | Default | Purpose |
|---|---|---|
| `minSharedKeywords` | 2 | A single shared generic word (like "remove") does not create a link |
| `minSimilarity` | 0.1 | Minimum Jaccard similarity |
| `maxKeywordShare` | 0.4 | Ignore keywords on more than 40% of cards |
| `minCardsForKeywordShare` | 10 | Only apply the rule above to decks of 10+ cards |
| `mergeTypos` | true | Merge misspelled keywords (edit distance) |

### 3.3 BFS: weak-topic review

`relatedTo(seeds, maxDepth: 2, limit: 10)` runs a **multi-source BFS**. The seeds are the cards rated "Still learning" in the session; all of them start in the queue at depth 0.

```text
relatedTo(seeds, maxDepth, limit):
    queue   <- every seed at depth 0
    visited <- seeds
    result  <- []
    while queue is not empty:
        card <- queue.dequeue()
        result.append(card)
        if |result| = limit: stop
        if card.depth = maxDepth: continue
        for each neighbour of card, strongest link first:
            if neighbour not in visited:
                visited.add(neighbour)
                neighbour.depth <- card.depth + 1
                neighbour.via   <- card          # parent in the BFS tree
                queue.enqueue(neighbour)
    return result
```

Because BFS explores level by level, the result lists the missed cards first, then cards **one link** away, then **two links** away. Each card appears once, at its shortest distance from any missed card. We use BFS rather than DFS here because DFS would follow one chain of related cards deep into the deck before looking at the other direct neighbours, so the most relevant cards could come last.

### 3.4 DFS: topic detection

`topicClusters()` finds the **connected components** of the graph with an iterative DFS (an explicit stack, so a large deck cannot overflow the call stack):

```text
topicClusters():
    visited <- {}
    for each card in deck order:
        if card in visited: continue
        component <- []
        stack <- [card];  visited.add(card)
        while stack is not empty:
            current <- stack.pop()
            component.append(current)
            for each neighbour of current:
                if neighbour not in visited:
                    visited.add(neighbour);  stack.push(neighbour)
        label the component with its 3 most frequent keywords
    return components, largest first
```

Each component is a topic: a group of cards connected by shared terms. Cards with no links form one-card topics.

### 3.5 Complexity

With V cards, E edges, K distinct keywords, L the typical keyword length, and df(k) the number of cards containing keyword k:

| Step | Time | Space |
|---|---|---|
| Keyword extraction | O(total text length) | O(V · keywords per card) |
| Typo merging | O(K² · L²) worst case (early exit makes it much faster in practice) | O(K) |
| Edge building via inverted index | O(Σ df(k)²), at most O(V²) per keyword | O(V + E) |
| BFS (`relatedTo`) | **O(V + E)** | O(V) |
| DFS (`topicClusters`) | **O(V + E)** | O(V) |

On our 16-card sample deck, building the graph takes about 1–2 ms in plain Dart.

---

## 4. Algorithm 2: Levenshtein edit distance

**Code:** [lib/core/algorithms/edit_distance.dart](lib/core/algorithms/edit_distance.dart) and [lib/core/algorithms/fuzzy_search.dart](lib/core/algorithms/fuzzy_search.dart)

### 4.1 Idea

The **edit distance** between two words is the smallest number of single-character **insertions, deletions and substitutions** that turn one into the other. "algoritm" → "algorithm" is 1 (insert "h"). Small distances mean probable typos.

### 4.2 Dynamic programming (Wagner–Fischer)

Let D[i][j] be the distance between the first i characters of a and the first j characters of b:

```text
D[i][0] = i                      (delete i characters)
D[0][j] = j                      (insert j characters)
D[i][j] = min( D[i-1][j]   + 1,                      delete a[i]
               D[i][j-1]   + 1,                      insert b[j]
               D[i-1][j-1] + (a[i] == b[j] ? 0 : 1)  match or substitute )
```

The answer is the bottom-right cell. Example table for "algoritm" → "algorithm" (output of our demo script):

```text
          a  l  g  o  r  i  t  h  m
       0  1  2  3  4  5  6  7  8  9
    a  1  0  1  2  3  4  5  6  7  8
    l  2  1  0  1  2  3  4  5  6  7
    g  3  2  1  0  1  2  3  4  5  6
    o  4  3  2  1  0  1  2  3  4  5
    r  5  4  3  2  1  0  1  2  3  4
    i  6  5  4  3  2  1  0  1  2  3
    t  7  6  5  4  3  2  1  0  1  2
    m  8  7  6  5  4  3  2  1  1  1     -> distance 1
```

### 4.3 Optimizations

- **Two rows only.** Each row depends only on the row above, so we keep two rows: **O(m · n) time, O(min(m, n)) memory**.
- **Early exit.** When a maximum `max` is given (the typo limit), the computation stops as soon as every cell in a row exceeds it, because the values in later rows cannot decrease.
- **Length check.** If the lengths differ by more than `max`, the answer is known without building any table.

### 4.4 Prefix distance

`prefixDistance(query, text)` is the same table, but the answer is the **smallest value in the last row**. That gives the distance from the query to the closest *beginning* of the text. "colision" is 2 edits from "collisions" but only 1 from its prefix "collision". This handles plurals and typos made while a word is still being typed.

### 4.5 Typo rule

`EditDistance.isTypoOf(a, b)` accepts two words as the same word when:

| Shorter word's length | Edits allowed |
|---|---|
| 1–4 letters | 0 (one edit turns "tree" into "free") |
| 5–8 letters | 1 |
| 9+ letters | 2 |

and both words start with the same letter. Studies of spelling errors found that the first letter is rarely the wrong one [9], and most misspellings are a single edit [3].

### 4.6 Where it is used

| Use | How |
|---|---|
| **Answer grading** (offline fallback) | An expected keyword counts as covered if the answer contains it *or a typo of it*. The pass mark (45% of keywords) is unchanged. |
| **Global search** | Each query word is scored by its best match in a result: exact word 0.95, start of a word 0.85, typo 0.75 (−0.15 per extra edit), typo of the start of a word 0.70. Every query word must match. If the whole query appears as written, the result scores 1.0. Title matches rank above body matches. |
| **Concept graph** | Keywords are visited from most to least frequent; each is merged into an earlier keyword it is a typo of, so the more common spelling wins. |

---

## 5. Integration with the app

All algorithm code is plain Dart with no Flutter or Firebase imports, so it can be tested and explained on its own. The screens only call it.

### 5.1 "Review weak topics" (BFS)

1. The student studies a deck and rates some cards "Still learning".
2. On the **Session Complete** screen, a new **Review weak topics** card appears: *"Owli linked the 2 cards you missed to 5 related cards in this deck."* It is shown only when BFS found related cards.
3. Tapping **Review N cards** starts a new session with the missed cards first, then related cards by distance (up to 10, the app's session limit).

Files: [study_session_screen.dart](lib/features/flashcards/presentation/screens/study_session_screen.dart) (new optional `findRelatedCards` parameter and the card), [deck_details_screen.dart](lib/features/flashcards/presentation/screens/deck_details_screen.dart) (builds the graph for the whole deck and starts the follow-up session).

### 5.2 "Topics in this deck" (DFS)

The deck page shows up to 5 topics (connected components with 2+ cards). Each row shows the topic's top keywords, "x/y learned" and a progress bar. Tapping a topic starts a session with that topic's cards, due cards first (using the app's existing spaced-repetition order). The graph is rebuilt only when the deck's cards change.

### 5.3 Typo tolerance (edit distance)

- **AI Reviewer, offline mode:** [local_ai_study_service.dart](lib/features/flashcards/data/services/local_ai_study_service.dart), method `evaluateAnswer`.
- **Global search:** [global_search_screen.dart](lib/features/home/presentation/screens/global_search_screen.dart). Each result's text is prepared once when the search index loads, not on every keystroke.

---

## 6. Results

All results below come from the demo scripts in [tools/](tools/) run on a 16-card sample deck, "Data Structures Midterm" ([tools/concept_graph/sample_deck.dart](tools/concept_graph/sample_deck.dart)).

### 6.1 Concept graph

16 cards, 12 edges, 1 typo merge ("dequeued" → "dequeue"). Topics found by DFS:

```mermaid
graph LR
  subgraph T0["bucket / collision / hash"]
    c11["c11: What is a hash table?"]
    c12["c12: What is a hash collision?"]
    c13["c13: How does chaining resolve collisions?"]
    c16["c16: What is open addressing?"]
  end
  subgraph T1["stack / top / add"]
    c01["c01: What is a stack?"]
    c02["c02: What does the push operation do on a stack?"]
    c03["c03: What does pop return?"]
  end
  subgraph T2["binary / tree / height"]
    c08["c08: What is a binary search tree?"]
    c09["c09: What is the height of a balanced binary tree with n nodes?"]
    c10["c10: What is an AVL tree?"]
  end
  subgraph T3["dequeue / front / queue"]
    c04["c04: What is a queue?"]
    c05["c05: What does dequeue do?"]
  end
  subgraph T4["first / graph / search"]
    c06["c06: Which traversal of a graph uses a queue?"]
    c07["c07: Which traversal of a graph uses a stack or recursion?"]
  end
  subgraph T5["case / largest / pivot"]
    c14["c14: What is the worst-case time of quicksort?"]
  end
  subgraph T6["equal / first / half"]
    c15["c15: Why is merge sort stable?"]
  end
  c01 ---|stack| c02
  c01 ---|stack| c03
  c02 ---|stack| c03
  c04 ---|queue| c05
  c06 ---|traversal| c07
  c08 ---|binary| c09
  c08 ---|search| c10
  c09 ---|binary| c10
  c11 ---|hash| c12
  c11 ---|hash| c13
  c12 ---|hash| c13
  c13 ---|collision| c16
```

The five multi-card topics match how a person would group the deck: hashing, stacks, trees, queues and graph traversal. The two sorting cards share no key terms, so they stay separate.

**BFS weak-topic queue** when the student misses c03 ("What does pop return?") and c11 ("What is a hash table?"):

```text
 1. depth 0  c03  seed      What does pop return?
 2. depth 0  c11  seed      What is a hash table?
 3. depth 1  c02  via c03   What does the push operation do on a stack?
 4. depth 1  c01  via c03   What is a stack?
 5. depth 1  c12  via c11   What is a hash collision?
 6. depth 1  c13  via c11   How does chaining resolve collisions?
 7. depth 2  c16  via c13   What is open addressing?
```

Before this project, the app would only offer to re-study c03 and c11. The queue now also covers the surrounding concepts, and "open addressing" is reached in two steps through "chaining".

### 6.2 Answer grading

Expected answer: *"Photosynthesis converts sunlight into chemical energy."* (pass = 45% of keywords)

| Student answer | Before (exact match) | After (edit distance) |
|---|---|---|
| "photosynthesys converts sunlite to chemicle energi" | 17%, **fail** | 50%, **pass** |
| "Fotosynthesis makes sugar from water." | 0%, fail | 0%, fail |
| "Plants absorb water through their roots." | 0%, fail | 0%, fail |

Spelling mistakes no longer fail a correct answer, while unrelated answers still fail.

### 6.3 Search

| Query | Before (substring) | After (ranked, with score) |
|---|---|---|
| "colision" | no results | c12 0.75, c13 0.70, c16 0.70 |
| "binery tree" | no results | c08 0.85, c09 0.85, c10 0.85 |
| "quee" | no results | no results (4-letter words need an exact match, by design) |
| "stack" | c01, c02, c03, c07 | c01, c02, c03, c07 (all 1.00) |

Exact searches return the same results as before; misspelled searches now find the right cards.

---

## 7. Testing

| Test file | Tests | Covers |
|---|---|---|
| [test/core/algorithms/edit_distance_test.dart](test/core/algorithms/edit_distance_test.dart) | 16 | Textbook distances (kitten/sitting = 3), symmetry, empty strings, early exit, two-row result equals the full table for 196 word pairs, prefix distance, typo rule |
| [test/core/algorithms/fuzzy_search_test.dart](test/core/algorithms/fuzzy_search_test.dart) | 10 | Phrase, exact, prefix and typo scores; every word must match; non-English letters |
| [test/features/flashcards/concept_graph_test.dart](test/features/flashcards/concept_graph_test.dart) | 18 | Keyword rules, edge rules, typo merging, BFS order, depth, parents and limits, DFS components and labels |
| [test/features/flashcards/local_ai_answer_grading_test.dart](test/features/flashcards/local_ai_answer_grading_test.dart) | 3 | Grading accepts misspelled correct answers and rejects wrong ones |
| [test/features/flashcards/weak_topic_review_test.dart](test/features/flashcards/weak_topic_review_test.dart) | 3 | The Review weak topics card appears, hides, and returns the right cards |
| [test/features/cosmic_ai_screens_test.dart](test/features/cosmic_ai_screens_test.dart) | +1 | Search finds a note from a misspelled query |

The 44 algorithm tests (first three files) use only Dart and pass. The app tests need the Flutter SDK:

```bash
flutter test
flutter analyze
```

---

## 8. How to run

**The app** (requires the Flutter SDK and the Firebase setup described in [docs/OWLI_APP_README.md](docs/OWLI_APP_README.md)):

```bash
flutter pub get
flutter run
```

**The demo scripts** (plain Dart, no Flutter needed):

```bash
# Concept graph: keywords, edges, BFS queue and DFS topics
dart tools/concept_graph/concept_graph_demo.dart

# Concept graph as a Mermaid diagram
dart tools/concept_graph/concept_graph_demo.dart --mermaid

# Edit distance: DP table, grading and search before/after
dart tools/edit_distance/edit_distance_demo.dart

# DP table for any two words
dart tools/edit_distance/edit_distance_demo.dart kitten sitting
```

---

## 9. Limitations and future work

- **Links need shared words.** Two cards about the same idea in different words ("LIFO" and "last in, first out") are not linked. Synonym lists or k-gram matching could help.
- **Two shared keywords are required for a link.** This avoids weak links but can miss links between very short cards. The threshold is a parameter.
- **Sound-alike spellings are not caught.** "Fotosynthesis" is not matched to "photosynthesis" because the first letter differs. A phonetic algorithm such as Soundex could handle this.
- **A swap of two letters costs 2 edits** ("teh" → "the"). The Damerau–Levenshtein variant counts it as 1.
- **Some different words look like typos.** "stack" and "stick" are 1 edit apart, so they are treated as the same word.
- **The graph covers one deck.** Linking cards across decks would need all decks loaded at once.
- **English only.** Stop words and plural rules are English; search itself works with any alphabet.

---

## 10. Files added and changed

**Added**

| File | Purpose |
|---|---|
| `lib/features/flashcards/domain/services/concept_graph.dart` | Algorithm 1: graph building, BFS, DFS |
| `lib/core/algorithms/edit_distance.dart` | Algorithm 2: Levenshtein distance, prefix distance, typo rule |
| `lib/core/algorithms/fuzzy_search.dart` | Typo-tolerant search scoring |
| `tools/concept_graph/` | Concept graph demo and sample deck |
| `tools/edit_distance/` | Edit distance demo |
| `test/core/algorithms/*`, `test/features/flashcards/concept_graph_test.dart`, `local_ai_answer_grading_test.dart`, `weak_topic_review_test.dart` | Tests |
| `docs/OWLI_APP_README.md` | The original app README |

**Changed** (existing app files)

| File | Change |
|---|---|
| `study_session_screen.dart` | Review weak topics card |
| `deck_details_screen.dart` | Builds the concept graph; Topics in this deck section |
| `local_ai_study_service.dart` | Typo-tolerant answer grading |
| `global_search_screen.dart` | Typo-tolerant, ranked search |
| `test/features/cosmic_ai_screens_test.dart` | One added search test |

---

## 11. References

1. Cormen, T. H., Leiserson, C. E., Rivest, R. L., & Stein, C. (2022). *Introduction to Algorithms* (4th ed.). MIT Press. (Breadth-first search, depth-first search, dynamic programming.)
2. Russell, S., & Norvig, P. (2020). *Artificial Intelligence: A Modern Approach* (4th ed.). Pearson. (Uninformed search: BFS and DFS.)
3. Damerau, F. J. (1964). A technique for computer detection and correction of spelling errors. *Communications of the ACM, 7*(3), 171–176.
4. Hopcroft, J., & Tarjan, R. (1973). Algorithm 447: Efficient algorithms for graph manipulation. *Communications of the ACM, 16*(6), 372–378. (Connected components with DFS.)
5. Jaccard, P. (1912). The distribution of the flora in the alpine zone. *New Phytologist, 11*(2), 37–50.
6. Levenshtein, V. I. (1966). Binary codes capable of correcting deletions, insertions, and reversals. *Soviet Physics Doklady, 10*(8), 707–710.
7. Manning, C. D., Raghavan, P., & Schütze, H. (2008). *Introduction to Information Retrieval*. Cambridge University Press. (Inverted indexes, stop words, edit distance for tolerant retrieval.)
8. Wagner, R. A., & Fischer, M. J. (1974). The string-to-string correction problem. *Journal of the ACM, 21*(1), 168–173.
9. Pollock, J. J., & Zamora, A. (1984). Automatic spelling correction in scientific and scholarly text. *Communications of the ACM, 27*(4), 358–368.
10. DreiLunar et al. (2026). *Owli* [Source code]. GitHub. https://github.com/DreiLunar/Owli

---

## 12. Acknowledgments

The Owli app was designed and built by the 3rd-year development team: **Edrian Angsioco**, **Nathaniel Abrigo**, **Von Andrei Lunar** and **Christine Nicole Miranda**. This project adds AI features on top of their work.

---

<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:6D28D9,50:8B5CF6,100:C4B5FD&height=220&section=footer&text=✦%20OWLI%20AI%20✦&fontSize=55&fontColor=FFFFFF&fontAlignY=40&desc=Study%20smarter.%20Stay%20focused.%20Learn%20better.&descAlignY=60&descSize=16&animation=twinkling" width="100%" />

<sub>Made with 💜 by the Owli AI team, on top of the Owli app by the Owli Development Team.</sub>

</div>

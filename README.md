<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:6D28D9,50:8B5CF6,100:C4B5FD&height=260&section=header&text=✦%20OWLI%20✦&fontSize=85&fontColor=FFFFFF&fontAlignY=38&desc=★%20Concept%20Graph%20Search%20and%20Edit%20Distance%20★&descAlignY=58&descSize=17&animation=twinkling" width="100%" />

</div>

<div align="center">

# Owli: Concept Graph Search and Edit Distance

### 🦉 Study smarter. Stay focused. Learn better.

<br/>

<a href="https://drive.google.com/file/d/1yuL5mLrijQczMJfmg9lz2V4bcAMUZ3Nm/view?usp=sharing"><img src="https://img.shields.io/badge/%E2%96%B6%20Watch%20our%20video%20presentation-Google%20Drive-6D28D9?style=for-the-badge&logo=googledrive&logoColor=white" alt="Watch our video presentation" height="40" /></a>

**🎬 [Watch our video presentation](https://drive.google.com/file/d/1yuL5mLrijQczMJfmg9lz2V4bcAMUZ3Nm/view?usp=sharing)**

<br/>

![Flutter](https://img.shields.io/badge/Flutter-Framework-7C3AED?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-Language-8B5CF6?style=for-the-badge&logo=dart&logoColor=white)
![Graph Search](https://img.shields.io/badge/Graph_Search-BFS_%26_DFS-A78BFA?style=for-the-badge)
![Dynamic Programming](https://img.shields.io/badge/Dynamic_Programming-Edit_Distance-C4B5FD?style=for-the-badge)

<br/>

[Video](https://drive.google.com/file/d/1yuL5mLrijQczMJfmg9lz2V4bcAMUZ3Nm/view?usp=sharing) • [Team](#1-team-and-contributions) • [Algorithm 1](#3-algorithm-1-concept-graph-with-bfs-and-dfs) • [Algorithm 2](#4-algorithm-2-levenshtein-edit-distance) • [Code](#6-where-the-code-is) • [Results](#7-results) • [How to run](#9-how-to-run)

</div>

---

This repository is a fork of **Owli** ([DreiLunar/Owli](https://github.com/DreiLunar/Owli)), a Flutter study companion app built by our 3rd-year partner team. We added two classic (non-machine-learning) algorithms to improve the app:

| # | Algorithm | What it does in Owli |
|---|---|---|
| 1 | **Concept graph with BFS and DFS** | Suggests cards related to the ones you got wrong, and groups a deck into topics |
| 2 | **Levenshtein edit distance** | Lets answer checking and search handle spelling mistakes |

The original app documentation is in [docs/OWLI_APP_README.md](docs/OWLI_APP_README.md).

---

## Contents

1. [Team and contributions](#1-team-and-contributions)
2. [Problems we found](#2-problems-we-found)
3. [Algorithm 1: Concept graph with BFS and DFS](#3-algorithm-1-concept-graph-with-bfs-and-dfs)
4. [Algorithm 2: Levenshtein edit distance](#4-algorithm-2-levenshtein-edit-distance)
5. [Integration with the app](#5-integration-with-the-app)
6. [Where the code is](#6-where-the-code-is)
7. [Results](#7-results)
8. [Testing](#8-testing)
9. [How to run](#9-how-to-run)
10. [Limitations](#10-limitations)
11. [References](#11-references)
12. [Acknowledgments](#12-acknowledgments)

---

## 1. Team and contributions

| Member | Contributions |
|---|---|
| **Calog, Chester King** | Research, testing, documentation |
| **Camba, Ralph Vincent** | Research, testing, documentation |
| **Crisostomo, Erix Steven L.** | Algorithm implementation and app integration, video presentation |
| **Gonda, Paul Raimiel C.** | Algorithm implementation and app integration, video presentation |

---

## 2. Problems we found

| Problem in Owli | Our fix |
|---|---|
| When you get a card wrong, the app doesn't point you to related cards you're probably also weak on. | BFS on a concept graph |
| A deck shows overall progress only, not which topics inside it are strong or weak. | DFS on a concept graph |
| The offline answer checker marks a correct answer wrong if a word is misspelled. | Edit distance |
| Search finds nothing if you make a typo, and results aren't ranked. | Edit distance |

---

## 3. Algorithm 1: Concept graph with BFS and DFS

**Code:** [concept_graph.dart](lib/features/flashcards/domain/services/concept_graph.dart)

### 3.1 Idea

We turn a deck into a graph:

- Each **flashcard** is a **node**.
- Two cards are joined by an **edge** when they share important words (keywords).

Then two classic searches answer two study questions:

- **BFS:** "I got these cards wrong. What else should I review?"
- **DFS:** "What topics are in this deck?"

### 3.2 Building the graph

1. Take the keywords from each card: lowercase the text, remove common words ("the", "what", "is"...) and plural endings ("stacks" → "stack").
2. Fix misspelled keywords with edit distance (Algorithm 2), so "algoritm" counts as "algorithm".
3. Connect two cards if they share at least **2 keywords**. In bigger decks, words that appear on almost every card (like the subject name) are ignored.

### 3.3 BFS: "Review weak topics"

BFS starts from all the cards you got wrong at once and spreads out one step at a time:

```text
queue   <- the cards you got wrong
visited <- the cards you got wrong
while queue is not empty and we have fewer than 10 cards:
    card <- queue.dequeue()
    add card to the review list
    if card is less than 2 steps away from a wrong card:
        for each neighbour of card (most similar first):
            if neighbour not in visited:
                visited.add(neighbour)
                queue.enqueue(neighbour)
```

The review list starts with the cards you got wrong, then cards **1 step** away, then **2 steps** away. BFS fits this better than DFS: DFS would follow one chain of cards deep into the deck before checking the closest ones.

### 3.4 DFS: "Topics in this deck"

DFS finds the **connected components** of the graph. Each group of connected cards is one topic:

```text
for each card not yet visited:
    start a new topic
    stack <- [card]
    while stack is not empty:
        current <- stack.pop()
        add current to the topic
        push every unvisited neighbour of current onto the stack
    name the topic after its 3 most common keywords
```

### 3.5 Complexity

For V cards and E edges, both BFS and DFS run in **O(V + E)** time and use O(V) memory. Building the graph is O(V²) in the worst case. A 16-card deck takes about 1–2 ms.

---

## 4. Algorithm 2: Levenshtein edit distance

**Code:** [edit_distance.dart](lib/core/algorithms/edit_distance.dart), [fuzzy_search.dart](lib/core/algorithms/fuzzy_search.dart)

### 4.1 Idea

The **edit distance** between two words is the smallest number of letters you have to insert, delete or replace to turn one into the other. "algoritm" → "algorithm" is **1** (insert "h"). A small distance means the word is probably a typo.

### 4.2 Dynamic programming

We fill a table where D[i][j] is the distance between the first i letters of word a and the first j letters of word b:

```text
D[i][0] = i
D[0][j] = j
D[i][j] = min( D[i-1][j]   + 1,                       delete
               D[i][j-1]   + 1,                       insert
               D[i-1][j-1] + (a[i] == b[j] ? 0 : 1) ) replace (or match)
```

The answer is the bottom-right cell. For "algoritm" → "algorithm":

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

This takes **O(m · n)** time for words of length m and n. We only keep two rows of the table at a time, and stop early once the distance is clearly too big.

### 4.3 When is a word a typo?

| Word length | Mistakes allowed |
|---|---|
| 1–4 letters | 0 (otherwise "tree" would match "free") |
| 5–8 letters | 1 |
| 9+ letters | 2 |

The first letter must also match, since people rarely misspell the first letter [9]. A word also matches the beginning of a longer word, so "colision" finds "collisions".

---

## 5. Integration with the app

- **Review weak topics** (BFS): when a study session ends with cards marked "Still learning", the Session Complete screen shows a new card, e.g. *"Owli linked the 2 cards you missed to 5 related cards in this deck."* Tapping it starts a session with those cards. ([study_session_screen.dart](lib/features/flashcards/presentation/screens/study_session_screen.dart), [deck_details_screen.dart](lib/features/flashcards/presentation/screens/deck_details_screen.dart))
- **Topics in this deck** (DFS): the deck page lists its topics with a progress bar each. Tapping a topic studies just those cards. ([deck_details_screen.dart](lib/features/flashcards/presentation/screens/deck_details_screen.dart))
- **Answer checking** (edit distance): a misspelled keyword in the student's answer still counts. ([local_ai_study_service.dart](lib/features/flashcards/data/services/local_ai_study_service.dart))
- **Search** (edit distance): typos still find results, and the best matches are shown first. ([global_search_screen.dart](lib/features/home/presentation/screens/global_search_screen.dart))

### Screenshots

| Review weak topics (BFS) | Topics in this deck (DFS) | Search with a typo (edit distance) |
|:---:|:---:|:---:|
| <img src="docs/screenshots/review_weak_topics.png" width="260" alt="Session Complete screen with the Review weak topics card" /> | <img src="docs/screenshots/topics_in_this_deck.png" width="260" alt="Deck page with the Topics in this deck card" /> | <img src="docs/screenshots/typo_tolerant_search.png" width="260" alt="Search for colision finding the collision cards" /> |
| The student missed 2 cards; Owli found 5 related ones. | The deck split into 4 topics, each with its progress. | "colision" still finds the 3 collision cards. |

---

## 6. Where the code is

**Algorithms**

| File | What it contains |
|---|---|
| [lib/features/flashcards/domain/services/concept_graph.dart](lib/features/flashcards/domain/services/concept_graph.dart) | Algorithm 1: building the graph, BFS (`relatedTo`), DFS (`topicClusters`) |
| [lib/core/algorithms/edit_distance.dart](lib/core/algorithms/edit_distance.dart) | Algorithm 2: edit distance and the typo rule |
| [lib/core/algorithms/fuzzy_search.dart](lib/core/algorithms/fuzzy_search.dart) | Typo-tolerant search scoring (uses edit distance) |

**App integration**

| File | What changed |
|---|---|
| [study_session_screen.dart](lib/features/flashcards/presentation/screens/study_session_screen.dart) | Review weak topics card |
| [deck_details_screen.dart](lib/features/flashcards/presentation/screens/deck_details_screen.dart) | Builds the graph; Topics in this deck section |
| [local_ai_study_service.dart](lib/features/flashcards/data/services/local_ai_study_service.dart) | Answer checking with typos |
| [global_search_screen.dart](lib/features/home/presentation/screens/global_search_screen.dart) | Search with typos and ranking |

**Demo scripts and tests**

| Folder | What it contains |
|---|---|
| [tools/concept_graph/](tools/concept_graph/) | Concept graph demo and the sample deck |
| [tools/edit_distance/](tools/edit_distance/) | Edit distance demo (prints the DP table) |
| [test/core/algorithms/](test/core/algorithms/) | Edit distance and search tests |
| [test/features/flashcards/](test/features/flashcards/) | Concept graph, answer checking and weak-topic tests |

---

## 7. Results

All results come from our demo scripts ([tools/](tools/)) on a 16-card "Data Structures Midterm" sample deck.

### 7.1 Topics found by DFS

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

DFS found the same groups a person would: hashing, stacks, trees, queues and graph traversal.

### 7.2 Review list from BFS

The student got c03 ("What does pop return?") and c11 ("What is a hash table?") wrong:

```text
 1. c03  (got wrong)   What does pop return?
 2. c11  (got wrong)   What is a hash table?
 3. c02  1 step        What does the push operation do on a stack?
 4. c01  1 step        What is a stack?
 5. c12  1 step        What is a hash collision?
 6. c13  1 step        How does chaining resolve collisions?
 7. c16  2 steps       What is open addressing?
```

Before, the app would only offer c03 and c11 again.

### 7.3 Answer checking

Correct answer: *"Photosynthesis converts sunlight into chemical energy."*

| Student's answer | Before | After |
|---|---|---|
| "photosynthesys converts sunlite to chemicle energi" | Wrong | **Correct** |
| "Plants absorb water through their roots." | Wrong | Wrong |

### 7.4 Search

| Search | Before | After |
|---|---|---|
| "colision" | Nothing | 3 collision cards |
| "binery tree" | Nothing | 3 binary tree cards |
| "stack" | 4 stack cards | Same 4 cards |

---

## 8. Testing

We wrote 51 tests for the algorithms and the new screens:

| Test file | Tests |
|---|---|
| [edit_distance_test.dart](test/core/algorithms/edit_distance_test.dart) | 16 |
| [fuzzy_search_test.dart](test/core/algorithms/fuzzy_search_test.dart) | 10 |
| [concept_graph_test.dart](test/features/flashcards/concept_graph_test.dart) | 18 |
| [local_ai_answer_grading_test.dart](test/features/flashcards/local_ai_answer_grading_test.dart) | 3 |
| [weak_topic_review_test.dart](test/features/flashcards/weak_topic_review_test.dart) | 3 |
| [cosmic_ai_screens_test.dart](test/features/cosmic_ai_screens_test.dart) | 1 |

All **280** tests in the project pass, including ours.

---

## 9. How to run

```bash
flutter pub get

# Run the tests
flutter test

# Run the app in Chrome (uses local sample storage)
flutter run -d chrome -t lib/shell_preview.dart

# Demo scripts for the algorithms
dart tools/concept_graph/concept_graph_demo.dart
dart tools/edit_distance/edit_distance_demo.dart
```

---

## 10. Limitations

- Cards only link if they use the same words: "LIFO" and "last in, first out" are not linked.
- Sound-alike spellings aren't caught: "Fotosynthesis" doesn't match "photosynthesis".
- Some different words look like typos: "stack" and "stick" are 1 letter apart.
- Keyword rules are for English only.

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

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:6D28D9,50:8B5CF6,100:C4B5FD&height=220&section=footer&text=✦%20OWLI%20✦&fontSize=55&fontColor=FFFFFF&fontAlignY=40&desc=Study%20smarter.%20Stay%20focused.%20Learn%20better.&descAlignY=60&descSize=16&animation=twinkling" width="100%" />

<sub>Made with 💜 by the Owli team, on top of the Owli app by the Owli Development Team.</sub>

</div>

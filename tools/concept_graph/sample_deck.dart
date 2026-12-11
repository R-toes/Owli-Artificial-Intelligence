// ignore_for_file: avoid_relative_lib_imports

// A sample "Data Structures" deck used by the demo script and the README.

import '../../lib/features/flashcards/domain/models/flashcard.dart';

const String sampleDeckTitle = 'Data Structures Midterm';

/// Cards the learner marked "Still learning" in the demo session.
const List<String> sampleMissedCardIds = <String>['c03', 'c11'];

List<Flashcard> sampleDeck() {
  final DateTime t = DateTime.utc(2026, 12, 1);
  Flashcard card(String id, String front, String back) => Flashcard(
    id: id,
    deckId: 'demo',
    front: front,
    back: back,
    createdAt: t,
    updatedAt: t,
  );

  return <Flashcard>[
    card(
      'c01',
      'What is a stack?',
      'A LIFO collection where elements are pushed and popped at the top.',
    ),
    card(
      'c02',
      'What does the push operation do on a stack?',
      'Adds an element to the top of the stack.',
    ),
    card(
      'c03',
      'What does pop return?',
      'It removes and returns the element at the top of the stack.',
    ),
    card(
      'c04',
      'What is a queue?',
      'A FIFO collection: elements are enqueued at the rear and dequeued from the front.',
    ),
    card(
      'c05',
      'What does dequeue do?',
      'Removes the element at the front of the queue.',
    ),
    card(
      'c06',
      'Which traversal of a graph uses a queue?',
      'Breadth-first search visits vertices level by level using a queue.',
    ),
    card(
      'c07',
      'Which traversal of a graph uses a stack or recursion?',
      'Depth-first search follows one branch as deep as possible using a stack.',
    ),
    card(
      'c08',
      'What is a binary search tree?',
      'A binary tree where left children are smaller and right children are larger than the node.',
    ),
    card(
      'c09',
      'What is the height of a balanced binary tree with n nodes?',
      'O(log n), because each level doubles the number of nodes.',
    ),
    card(
      'c10',
      'What is an AVL tree?',
      'A self-balancing binary search tree that keeps subtree heights within one.',
    ),
    card(
      'c11',
      'What is a hash table?',
      'Stores key-value pairs in buckets chosen by a hash function.',
    ),
    card(
      'c12',
      'What is a hash collision?',
      'Two different keys produce the same bucket index.',
    ),
    card(
      'c13',
      'How does chaining resolve collisions?',
      'Each bucket keeps a linked list of entries that hash to it.',
    ),
    card(
      'c16',
      'What is open addressing?',
      'Instead of chaining, it resolves collisions by probing for the next empty slot.',
    ),
    card(
      'c14',
      'What is the worst-case time of quicksort?',
      'O(n^2), when the pivot is always the smallest or largest element.',
    ),
    card(
      'c15',
      'Why is merge sort stable?',
      'Equal elements keep their order because the merge step takes from the left half first.',
    ),
  ];
}

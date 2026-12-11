import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:owli/features/flashcards/domain/models/flashcard.dart';
import 'package:owli/features/flashcards/domain/services/concept_graph.dart';
import 'package:owli/features/flashcards/domain/services/study_session_controller.dart';
import 'package:owli/features/flashcards/presentation/screens/study_session_screen.dart';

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

final List<Flashcard> _deck = <Flashcard>[
  _card(
    's1',
    'What is a stack?',
    'A LIFO collection; push and pop at the top.',
  ),
  _card('s2', 'What does push do on a stack?', 'Adds an element to the top.'),
  _card('s3', 'What does pop do on a stack?', 'Removes the top element.'),
  _card('x1', 'Who wrote Hamlet?', 'William Shakespeare.'),
];

void main() {
  final ConceptGraph graph = ConceptGraph.build(_deck);

  List<RelatedCard> findRelated(List<Flashcard> missed) =>
      graph.relatedTo(missed.map((Flashcard card) => card.id), limit: 10);

  Future<void> tapControl(WidgetTester tester, String key) async {
    final Finder finder = find.byKey(ValueKey<String>(key));
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Opens the session from a host page and returns a getter for the route
  /// result once the session screen closes.
  Future<List<Flashcard>? Function()> openSession(
    WidgetTester tester,
    List<Flashcard> sessionCards,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    List<Flashcard>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => TextButton(
            key: const ValueKey<String>('open_session'),
            onPressed: () async {
              result = await Navigator.of(context).push<List<Flashcard>>(
                MaterialPageRoute<List<Flashcard>>(
                  builder: (_) => StudySessionScreen(
                    deckTitle: 'Data Structures',
                    session: StudySessionController(
                      deckId: 'deck',
                      cards: sessionCards,
                    ),
                    findRelatedCards: findRelated,
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey<String>('open_session')));
    await tester.pumpAndSettle();
    return () => result;
  }

  Future<void> rate(WidgetTester tester, String button) async {
    await tapControl(tester, 'toggle_answer_button');
    await tapControl(tester, button);
  }

  group('Weak topic review', () {
    testWidgets('offers missed and related cards and returns them', (
      tester,
    ) async {
      final List<Flashcard>? Function() result = await openSession(
        tester,
        <Flashcard>[_deck[0], _deck[3]],
      );

      await rate(tester, 'still_learning_button'); // s1 missed
      await rate(tester, 'got_it_button'); // x1

      expect(
        find.byKey(const ValueKey<String>('weak_topic_card')),
        findsOneWidget,
      );
      expect(find.text('Review 3 cards'), findsOneWidget);

      await tapControl(tester, 'review_weak_topics_button');

      expect(find.byType(StudySessionScreen), findsNothing);
      expect(result()!.map((Flashcard card) => card.id).toList(), <String>[
        's1',
        's2',
        's3',
      ]);
    });

    testWidgets('is hidden when every card was answered correctly', (
      tester,
    ) async {
      await openSession(tester, <Flashcard>[_deck[0], _deck[3]]);

      await rate(tester, 'got_it_button');
      await rate(tester, 'got_it_button');

      expect(find.text('Session Complete!'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('weak_topic_card')),
        findsNothing,
      );
    });

    testWidgets('is hidden when the missed card has no related cards', (
      tester,
    ) async {
      await openSession(tester, <Flashcard>[_deck[3]]);

      await rate(tester, 'still_learning_button'); // x1 has no links

      expect(find.text('Session Complete!'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('weak_topic_card')),
        findsNothing,
      );
    });
  });
}

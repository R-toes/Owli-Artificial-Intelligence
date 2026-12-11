import 'package:flutter_test/flutter_test.dart';

import 'package:owli/features/flashcards/data/services/local_ai_study_service.dart';
import 'package:owli/features/flashcards/domain/services/ai_study_service.dart';

void main() {
  const LocalAiStudyService service = LocalAiStudyService(
    simulatedDelay: Duration.zero,
  );
  const String expected =
      'Photosynthesis converts sunlight into chemical energy.';

  Future<AiReviewFeedback> grade(String answer) => service.evaluateAnswer(
    noteTitle: 'Plant biology',
    noteBody: expected,
    question: 'What does photosynthesis do?',
    expectedAnswer: expected,
    userAnswer: answer,
  );

  group('Offline answer grading', () {
    test('accepts a correct answer with spelling mistakes', () async {
      // Exact matching would only find "converts" (1 of 6 keywords).
      // With edit distance "photosynthesys" and "energi" also count: 3 of 6.
      final AiReviewFeedback feedback = await grade(
        'photosynthesys converts sunlite to chemicle energi',
      );

      expect(feedback.isCorrect, isTrue);
      expect(feedback.usedLocalFallback, isTrue);
    });

    test('still rejects an answer about something else', () async {
      final AiReviewFeedback feedback = await grade(
        'Plants absorb water through their roots.',
      );

      expect(feedback.isCorrect, isFalse);
      expect(feedback.weakArea, 'Plant biology');
    });

    test('accepts the exact answer', () async {
      expect((await grade(expected)).isCorrect, isTrue);
    });
  });
}

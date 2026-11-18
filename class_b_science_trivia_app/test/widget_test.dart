import 'package:class_b_science_trivia_app/models/quiz_attempt.dart';
import 'package:class_b_science_trivia_app/models/trivia_question.dart';
import 'package:class_b_science_trivia_app/screens/review_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final questions = List<TriviaQuestion>.generate(
    5,
    (index) => TriviaQuestion(
      category: 'Science & Nature',
      question: 'Sample science question ${index + 1}?',
      correctAnswer: index.isEven ? 'True' : 'False',
    ),
  );

  test('attempt score is calculated once from its five answers', () {
    final attempt = QuizAttempt(
      roundId: 'round-1',
      questions: questions,
      answers: const ['True', 'True', 'True', 'False', 'False'],
    );

    expect(attempt.correctCount, 3);
    expect(() => attempt.answers.add('True'), throwsUnsupportedError);
  });

  testWidgets('review lists each answer, final score, and round ID', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final attempt = QuizAttempt(
      roundId: 'round-123',
      questions: questions,
      answers: const ['True', 'False', 'True', 'False', 'False'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ReviewScreen(
          attempt: attempt,
          state: TriviaAppState.readyToSubmit,
          statusMessage: null,
          onSubmit: () {},
          onRetrySave: () {},
          onRetryVerification: () {},
          onReplay: () {},
          onSignOut: () {},
        ),
      ),
    );

    expect(find.text('Final score'), findsOneWidget);
    expect(find.text('4/5'), findsOneWidget);
    expect(find.text('round-123'), findsOneWidget);
    expect(find.text('Your Answer: True'), findsNWidgets(2));
    expect(find.text('Your Answer: False'), findsNWidgets(3));
    expect(find.text('Question 5'), findsOneWidget);
  });
}

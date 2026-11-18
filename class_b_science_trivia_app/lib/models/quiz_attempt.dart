import 'trivia_question.dart';

class QuizAttempt {
  QuizAttempt({
    required this.roundId,
    required List<TriviaQuestion> questions,
    required List<String> answers,
  }) : questions = List.unmodifiable(questions),
       answers = List.unmodifiable(answers) {
    if (roundId.isEmpty ||
        this.questions.length != 5 ||
        this.answers.length != 5) {
      throw ArgumentError(
        'A quiz attempt must contain a round ID and five answers.',
      );
    }
  }

  final String roundId;
  final List<TriviaQuestion> questions;
  final List<String> answers;

  int get correctCount => List.generate(
    questions.length,
    (index) => questions[index].isCorrect(answers[index]) ? 1 : 0,
  ).fold(0, (total, isCorrect) => total + isCorrect);
}

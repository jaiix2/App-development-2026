class TriviaQuestion {
  const TriviaQuestion({
    required this.category,
    required this.question,
    required this.correctAnswer,
  });

  final String category;
  final String question;
  final String correctAnswer;

  bool isCorrect(String answer) => answer == correctAnswer;
}

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/trivia_question.dart';

enum TriviaErrorKind { timeout, invalidData, network }

class TriviaException implements Exception {
  const TriviaException(this.kind, this.message);

  final TriviaErrorKind kind;
  final String message;

  @override
  String toString() => message;
}

class TriviaService {
  TriviaService({http.Client? client}) : _client = client ?? http.Client();

  static final Uri _endpoint = Uri.parse(
    'https://opentdb.com/api.php'
    '?amount=5&category=17&difficulty=medium&type=boolean&encode=url3986',
  );

  final http.Client _client;
  DateTime? _lastRequestStartedAt;

  Future<List<TriviaQuestion>> fetchQuestions() async {
    final previousStart = _lastRequestStartedAt;
    if (previousStart != null) {
      final elapsed = DateTime.now().difference(previousStart);
      const minimumRetryDelay = Duration(seconds: 5);
      if (elapsed < minimumRetryDelay) {
        await Future<void>.delayed(minimumRetryDelay - elapsed);
      }
    }
    _lastRequestStartedAt = DateTime.now();

    late final http.Response response;
    try {
      response = await _client
          .get(_endpoint)
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const TriviaException(
        TriviaErrorKind.timeout,
        'The trivia request timed out. Check your connection and retry.',
      );
    } on http.ClientException {
      throw const TriviaException(
        TriviaErrorKind.network,
        'The trivia service could not be reached. Check your connection and retry.',
      );
    }

    if (response.statusCode != 200) {
      throw TriviaException(
        TriviaErrorKind.network,
        'The trivia service returned HTTP ${response.statusCode}. Please retry.',
      );
    }

    try {
      final decodedBody = jsonDecode(response.body);
      if (decodedBody is! Map<String, dynamic> ||
          decodedBody['response_code'] != 0 ||
          decodedBody['results'] is! List<dynamic>) {
        throw const FormatException('Invalid trivia response envelope.');
      }

      final results = decodedBody['results'] as List<dynamic>;
      if (results.length != 5) {
        throw const FormatException(
          'The trivia response did not contain five questions.',
        );
      }

      return results.map(_parseQuestion).toList(growable: false);
    } on FormatException catch (error) {
      throw TriviaException(
        TriviaErrorKind.invalidData,
        'The trivia service returned invalid or malformed data. (${error.message})',
      );
    } on ArgumentError {
      throw const TriviaException(
        TriviaErrorKind.invalidData,
        'The trivia service returned malformed URL-encoded data.',
      );
    } on TypeError {
      throw const TriviaException(
        TriviaErrorKind.invalidData,
        'The trivia service returned data in an unexpected format.',
      );
    }
  }

  TriviaQuestion _parseQuestion(dynamic rawQuestion) {
    if (rawQuestion is! Map<String, dynamic>) {
      throw const FormatException('A question result is not an object.');
    }

    final category = _decodeRequiredString(rawQuestion, 'category');
    final question = _decodeRequiredString(rawQuestion, 'question');
    final difficulty = _decodeRequiredString(rawQuestion, 'difficulty');
    final type = _decodeRequiredString(rawQuestion, 'type');
    final correctAnswer = _decodeRequiredString(rawQuestion, 'correct_answer');
    final rawIncorrectAnswers = rawQuestion['incorrect_answers'];

    if (category != 'Science & Nature' ||
        difficulty != 'medium' ||
        type != 'boolean' ||
        question.trim().isEmpty ||
        rawIncorrectAnswers is! List<dynamic> ||
        rawIncorrectAnswers.length != 1) {
      throw const FormatException(
        'A question does not match the requested quiz.',
      );
    }

    final incorrectAnswers = rawIncorrectAnswers
        .map((answer) {
          if (answer is! String) {
            throw const FormatException('An answer is not text.');
          }
          return Uri.decodeComponent(answer);
        })
        .toList(growable: false);

    final answerSet = <String>{correctAnswer, ...incorrectAnswers};
    if (answerSet.length != 2 ||
        !answerSet.contains('True') ||
        !answerSet.contains('False') ||
        (correctAnswer != 'True' && correctAnswer != 'False')) {
      throw const FormatException(
        'A question does not have exactly True and False answers.',
      );
    }

    return TriviaQuestion(
      category: category,
      question: question,
      correctAnswer: correctAnswer,
    );
  }

  String _decodeRequiredString(Map<String, dynamic> source, String key) {
    final value = source[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('Missing or invalid $key.');
    }
    return Uri.decodeComponent(value);
  }
}

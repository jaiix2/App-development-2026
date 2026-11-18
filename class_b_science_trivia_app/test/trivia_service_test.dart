import 'dart:convert';

import 'package:class_b_science_trivia_app/services/trivia_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test(
    'requests and decodes exactly five valid URL-encoded questions',
    () async {
      final client = _StubClient(_responseBody(_validResults()));
      final service = TriviaService(client: client);

      final questions = await service.fetchQuestions();

      expect(questions, hasLength(5));
      expect(questions.first.category, 'Science & Nature');
      expect(questions.first.question, 'Does rock & water exist?');
      expect(questions.first.correctAnswer, 'True');
      expect(client.requestUri!.queryParameters, {
        'amount': '5',
        'category': '17',
        'difficulty': 'medium',
        'type': 'boolean',
        'encode': 'url3986',
      });
    },
  );

  test(
    'rejects wrong category, wrong answer set, malformed encoding, and count',
    () async {
      final wrongCategory = _validResults();
      wrongCategory[0]['category'] = 'Science%20%26%20Math';
      await _expectInvalidResults(wrongCategory);

      final wrongAnswers = _validResults();
      wrongAnswers[0]['incorrect_answers'] = ['True'];
      await _expectInvalidResults(wrongAnswers);

      final malformedEncoding = _validResults();
      malformedEncoding[0]['question'] = 'Malformed%ZZ';
      await _expectInvalidResults(malformedEncoding);

      await _expectInvalidResults(_validResults()..removeLast());
    },
  );
}

Future<void> _expectInvalidResults(List<Map<String, Object?>> results) async {
  final service = TriviaService(client: _StubClient(_responseBody(results)));
  await expectLater(service.fetchQuestions(), throwsA(isA<TriviaException>()));
}

String _responseBody(List<Map<String, Object?>> results) =>
    jsonEncode({'response_code': 0, 'results': results});

List<Map<String, Object?>> _validResults() => List.generate(
  5,
  (index) => {
    'category': 'Science%20%26%20Nature',
    'type': 'boolean',
    'difficulty': 'medium',
    'question': 'Does%20rock%20%26%20water%20exist%3F',
    'correct_answer': index.isEven ? 'True' : 'False',
    'incorrect_answers': [index.isEven ? 'False' : 'True'],
  },
);

class _StubClient extends http.BaseClient {
  _StubClient(this.body);

  final String body;
  Uri? requestUri;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requestUri = request.url;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
    );
  }
}

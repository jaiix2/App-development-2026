import 'package:flutter/material.dart';

import '../models/quiz_attempt.dart';

enum TriviaAppState {
  signedOut,
  loading,
  playing,
  readyToSubmit,
  submitting,
  verifying,
  cloudVerified,
  authError,
  requestErrors,
  saveUnknown,
  permissionDenied,
  verificationUnavailable,
}

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({
    required this.attempt,
    required this.state,
    required this.statusMessage,
    required this.onSubmit,
    required this.onRetrySave,
    required this.onRetryVerification,
    required this.onReplay,
    required this.onSignOut,
    super.key,
  });

  final QuizAttempt attempt;
  final TriviaAppState state;
  final String? statusMessage;
  final VoidCallback onSubmit;
  final VoidCallback onRetrySave;
  final VoidCallback onRetryVerification;
  final VoidCallback onReplay;
  final VoidCallback onSignOut;

  bool get _isWorking =>
      state == TriviaAppState.submitting || state == TriviaAppState.verifying;

  bool get _hasUnresolvedSave =>
      state == TriviaAppState.submitting ||
      state == TriviaAppState.verifying ||
      state == TriviaAppState.saveUnknown ||
      state == TriviaAppState.permissionDenied ||
      state == TriviaAppState.authError ||
      state == TriviaAppState.verificationUnavailable;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isVerified = state == TriviaAppState.cloudVerified;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review your answers'),
        actions: [
          TextButton.icon(
            onPressed: _hasUnresolvedSave ? null : onSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Final score',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${attempt.correctCount}/5',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var index = 0; index < attempt.questions.length; index++)
                    _ReviewQuestion(
                      number: index + 1,
                      question: attempt.questions[index].question,
                      userAnswer: attempt.answers[index],
                      correctAnswer: attempt.questions[index].correctAnswer,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isVerified)
                    Text(
                      'Cloud verified',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const Text('Round ID'),
                  const SizedBox(height: 8),
                  SelectableText(attempt.roundId),
                  const SizedBox(height: 8),
                  Text('Score: ${attempt.correctCount}/5'),
                  Text(
                    'Verification Status: ${isVerified ? 'Cloud verified' : _statusLabel}',
                  ),
                  if (_isWorking) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ],
                  if (statusMessage != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        statusMessage!,
                        style: TextStyle(
                          color: state == TriviaAppState.cloudVerified
                              ? colors.primary
                              : colors.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (state == TriviaAppState.readyToSubmit ||
              state == TriviaAppState.permissionDenied ||
              state == TriviaAppState.authError)
            FilledButton.icon(
              onPressed: _isWorking ? null : onSubmit,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Save & Verify'),
            )
          else if (state == TriviaAppState.saveUnknown)
            FilledButton.icon(
              onPressed: _isWorking ? null : onRetrySave,
              icon: const Icon(Icons.sync),
              label: const Text('Reconcile Save'),
            )
          else if (state == TriviaAppState.verificationUnavailable)
            FilledButton.icon(
              onPressed: _isWorking ? null : onRetryVerification,
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Retry Verification'),
            )
          else if (state == TriviaAppState.cloudVerified)
            FilledButton.icon(
              onPressed: onReplay,
              icon: const Icon(Icons.replay),
              label: const Text('Play Again'),
            ),
        ],
      ),
    );
  }

  String get _statusLabel {
    switch (state) {
      case TriviaAppState.submitting:
        return 'Saving';
      case TriviaAppState.verifying:
        return 'Verifying';
      case TriviaAppState.saveUnknown:
        return 'Save status unknown';
      case TriviaAppState.verificationUnavailable:
        return 'Verification unavailable';
      case TriviaAppState.permissionDenied:
        return 'Permission denied';
      case TriviaAppState.authError:
        return 'Authentication required';
      case TriviaAppState.requestErrors:
        return 'Error';
      case TriviaAppState.cloudVerified:
        return 'Cloud verified';
      case TriviaAppState.signedOut:
        return 'Signed out';
      case TriviaAppState.loading:
        return 'Loading';
      case TriviaAppState.playing:
        return 'In progress';
      case TriviaAppState.readyToSubmit:
        return 'Not yet submitted';
    }
  }
}

class _ReviewQuestion extends StatelessWidget {
  const _ReviewQuestion({
    required this.number,
    required this.question,
    required this.userAnswer,
    required this.correctAnswer,
  });

  final int number;
  final String question;
  final String userAnswer;
  final String correctAnswer;

  @override
  Widget build(BuildContext context) {
    final isCorrect = userAnswer == correctAnswer;
    final resultColor = isCorrect
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Question $number',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(question),
          const SizedBox(height: 6),
          Text('Your Answer: $userAnswer'),
          Text('Correct Answer: $correctAnswer'),
          Text(
            isCorrect ? 'Result: Correct ✓' : 'Result: Incorrect ✗',
            style: TextStyle(color: resultColor, fontWeight: FontWeight.bold),
          ),
          const Divider(height: 20),
        ],
      ),
    );
  }
}

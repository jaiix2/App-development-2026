import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/quiz_attempt.dart';
import '../models/trivia_question.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/trivia_service.dart';
import 'review_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _triviaService = TriviaService();
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  TriviaAppState _state = TriviaAppState.loading;
  List<TriviaQuestion> _questions = const [];
  List<String?> _answers = List<String?>.filled(5, null);
  String _roundId = '';
  String? _statusMessage;
  String? _requestError;
  int _currentQuestionIndex = 0;
  bool _showReview = false;
  Map<String, Object?>? _frozenPayload;
  Future<void>? _transactionFuture;

  @override
  void initState() {
    super.initState();
    _startRound(isReplay: false);
  }

  Future<void> _startRound({required bool isReplay}) async {
    if (isReplay && _state != TriviaAppState.cloudVerified) {
      return;
    }

    final newRoundId = _firestoreService.createRoundId();
    setState(() {
      _roundId = newRoundId;
      _questions = const [];
      _answers = List<String?>.filled(5, null);
      _currentQuestionIndex = 0;
      _showReview = false;
      _frozenPayload = null;
      _transactionFuture = null;
      _statusMessage = null;
      _requestError = null;
      _state = TriviaAppState.loading;
    });
    await _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _state = TriviaAppState.loading;
      _requestError = null;
    });
    try {
      final questions = await _triviaService.fetchQuestions();
      if (!mounted) {
        return;
      }
      setState(() {
        _questions = questions;
        _state = TriviaAppState.playing;
      });
    } on TriviaException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _state = TriviaAppState.requestErrors;
        _requestError = error.message;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _state = TriviaAppState.requestErrors;
        _requestError = 'Unable to load trivia questions. $error';
      });
    }
  }

  void _retryQuestionRequest() {
    if (_state == TriviaAppState.requestErrors) {
      _loadQuestions();
    }
  }

  void _chooseAnswer(String answer) {
    if (_state != TriviaAppState.playing ||
        _answers[_currentQuestionIndex] != null) {
      return;
    }
    setState(() {
      _answers[_currentQuestionIndex] = answer;
    });
  }

  void _continue() {
    if (_answers[_currentQuestionIndex] == null ||
        _state != TriviaAppState.playing) {
      return;
    }
    setState(() {
      if (_currentQuestionIndex == 4) {
        _showReview = true;
        _state = TriviaAppState.readyToSubmit;
      } else {
        _currentQuestionIndex++;
      }
    });
  }

  QuizAttempt get _attempt => QuizAttempt(
    roundId: _roundId,
    questions: _questions,
    answers: _answers.whereType<String>().toList(growable: false),
  );

  Future<void> _submitOrReconcile() async {
    if (_state == TriviaAppState.submitting ||
        _state == TriviaAppState.verifying ||
        _state == TriviaAppState.verificationUnavailable ||
        _state == TriviaAppState.cloudVerified ||
        _questions.length != 5 ||
        _answers.any((answer) => answer == null)) {
      return;
    }

    _frozenPayload ??= _firestoreService.createAttemptPayload(
      correctCount: _attempt.correctCount,
    );
    setState(() {
      _state = TriviaAppState.submitting;
      _statusMessage = 'Saving this attempt to your account...';
    });

    try {
      // Reuse an in-flight future after timeout; a retry must not overlap a pending write.
      _transactionFuture ??= _firestoreService.saveAttempt(
        roundId: _roundId,
        payload: _frozenPayload!,
      );
      await _transactionFuture!.timeout(const Duration(seconds: 10));
      _transactionFuture = null;
      await _verifyAttempt();
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _state = TriviaAppState.saveUnknown;
          _statusMessage = 'Save status is unknown after 10 seconds. Reconcile this same round before replaying.';
        });
      }
    } on RoundCollisionException {
      _transactionFuture = null;
      if (mounted) {
        setState(() {
          _state = TriviaAppState.requestErrors;
          _statusMessage = 'A round ID collision was detected. Existing cloud data was not changed.';
        });
      }
    } on FirebaseException catch (error) {
      _transactionFuture = null;
      if (!mounted) {
        return;
      }
      setState(() {
        switch (error.code) {
          case 'permission-denied':
            _state = TriviaAppState.permissionDenied;
            _statusMessage = 'Permission denied while saving. Check your Firestore access and retry this same round.';
          case 'unauthenticated':
            _state = TriviaAppState.authError;
            _statusMessage = 'You are no longer signed in. Sign in again before reconciling this round.';
          case 'unavailable':
            _state = TriviaAppState.saveUnknown;
            _statusMessage = 'Save status is unknown because the service is unavailable. Reconcile the same round.';
          case 'resource-exhausted':
            _state = TriviaAppState.saveUnknown;
            _statusMessage = 'Save status is unknown because the service is busy. Reconcile the same round.';
          default:
            _state = TriviaAppState.saveUnknown;
            _statusMessage =
                'Save status is unknown (${error.code}). Reconcile this same round.';
        }
      });
    } catch (error) {
      _transactionFuture = null;
      if (mounted) {
        setState(() {
          _state = TriviaAppState.saveUnknown;
          _statusMessage =
              'Save status is unknown. Reconcile this same round before replaying. $error';
        });
      }
    }
  }

  Future<void> _verifyAttempt() async {
    if (_state == TriviaAppState.verifying ||
        _state == TriviaAppState.cloudVerified ||
        (_state != TriviaAppState.submitting &&
            _state != TriviaAppState.verificationUnavailable)) {
      return;
    }

    setState(() {
      _state = TriviaAppState.verifying;
      _statusMessage = 'Checking the saved document directly on the server...';
    });

    try {
      await _firestoreService
          .verifyAttempt(roundId: _roundId, correctCount: _attempt.correctCount)
          .timeout(const Duration(seconds: 10));
      if (mounted) {
        setState(() {
          _state = TriviaAppState.cloudVerified;
          _statusMessage = 'Cloud verified';
        });
      }
    } on FirebaseException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _state = TriviaAppState.verificationUnavailable;
        _statusMessage = switch (error.code) {
          'permission-denied' => 'Write acknowledged; verification unavailable. Retry Verification to read this same round.',
          'unauthenticated' => 'Write acknowledged; verification needs an authenticated account. Sign in and retry verification.',
          'unavailable' => 'Write acknowledged; the server is unavailable for verification. Retry this same round.',
          'resource-exhausted' => 'Write acknowledged; verification was rate-limited. Retry this same round.',
          _ =>
            'Write acknowledged; verification unavailable (${error.code}). Retry this same round.',
        };
      });
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _state = TriviaAppState.verificationUnavailable;
          _statusMessage = 'Write acknowledged; verification timed out. Retry Verification against this same round.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _state = TriviaAppState.verificationUnavailable;
          _statusMessage =
              'Write acknowledged; verification unavailable. Retry this same round. $error';
        });
      }
    }
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        setState(() {
          _statusMessage = error.message ?? error.code;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_state == TriviaAppState.loading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Science & Nature Trivia'),
          actions: [_signOutButton()],
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading five questions...'),
            ],
          ),
        ),
      );
    }

    if (_state == TriviaAppState.requestErrors && _questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Science & Nature Trivia'),
          actions: [_signOutButton()],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 48),
                const SizedBox(height: 12),
                Text(
                  _requestError ?? 'Unable to load questions.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _retryQuestionRequest,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_showReview) {
      return ReviewScreen(
        attempt: _attempt,
        state: _state,
        statusMessage: _statusMessage,
        onSubmit: _submitOrReconcile,
        onRetrySave: _submitOrReconcile,
        onRetryVerification: _verifyAttempt,
        onReplay: () => _startRound(isReplay: true),
        onSignOut: _signOut,
      );
    }

    return _buildQuestionScreen(context);
  }

  Widget _buildQuestionScreen(BuildContext context) {
    final question = _questions[_currentQuestionIndex];
    final selectedAnswer = _answers[_currentQuestionIndex];
    final isCorrect =
        selectedAnswer != null && question.isCorrect(selectedAnswer);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Science & Nature Trivia'),
        actions: [_signOutButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(
              'Question ${_currentQuestionIndex + 1} of 5',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Semantics(
              label: 'Progress: ${_currentQuestionIndex + 1} of 5 questions',
              child: LinearProgressIndicator(
                value: (_currentQuestionIndex + 1) / 5,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 28),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  question.question,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
            const SizedBox(height: 20),
            for (final answer in const ['True', 'False'])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  height: 56,
                  child: OutlinedButton(
                    onPressed: selectedAnswer == null
                        ? () => _chooseAnswer(answer)
                        : null,
                    child: Text(
                      answer,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
            if (selectedAnswer != null) ...[
              const SizedBox(height: 4),
              Semantics(
                liveRegion: true,
                child: Text(
                  isCorrect ? 'Correct ✓' : 'Incorrect ✗',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: isCorrect ? colors.primary : colors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: selectedAnswer == null ? null : _continue,
              child: Text(
                _currentQuestionIndex == 4 ? 'Review Answers' : 'Continue',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _signOutButton() => TextButton.icon(
    onPressed: _signOut,
    icon: const Icon(Icons.logout),
    label: const Text('Sign Out'),
  );
}

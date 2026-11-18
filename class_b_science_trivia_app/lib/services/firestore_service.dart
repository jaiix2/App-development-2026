import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const bool simulateVerificationDenied = bool.fromEnvironment(
  'SIMULATE_VERIFICATION_DENIED',
  defaultValue: false,
);

class RoundCollisionException implements Exception {
  const RoundCollisionException(this.roundId);

  final String roundId;

  @override
  String toString() => 'A different attempt already exists for round $roundId.';
}

class FirestoreService {
  FirestoreService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    bool simulateVerificationDeniedForTesting = simulateVerificationDenied,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _simulateVerificationDenied = simulateVerificationDeniedForTesting;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final bool _simulateVerificationDenied;
  bool _injectedDenialUsed = false;

  String createRoundId() => _firestore.collection('temp').doc().id;

  Map<String, Object?> createAttemptPayload({required int correctCount}) {
    if (correctCount < 0 || correctCount > 5) {
      throw ArgumentError.value(
        correctCount,
        'correctCount',
        'Must be between 0 and 5.',
      );
    }
    return Map.unmodifiable(<String, Object?>{
      'schemaVersion': 1,
      'variant': 'B',
      'categoryId': 17,
      'questionCount': 5,
      'correctCount': correctCount,
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveAttempt({
    required String roundId,
    required Map<String, Object?> payload,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unauthenticated',
        message: 'A signed-in user is required to save an attempt.',
      );
    }

    final ref = _firestore
        .collection('users')
        .doc(uid)
        .collection('attempts')
        .doc(roundId);

    // Read first so retries are idempotent and a conflicting round is never overwritten.
    await _firestore.runTransaction<void>((transaction) async {
      final existing = await transaction.get(ref);
      if (existing.exists) {
        final data = existing.data();
        if (data != null && _matchesPayload(data, payload)) {
          return;
        }
        throw RoundCollisionException(roundId);
      }
      transaction.set(ref, payload);
    });
  }

  Future<void> verifyAttempt({
    required String roundId,
    required int correctCount,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unauthenticated',
        message: 'A signed-in user is required to verify an attempt.',
      );
    }

    final ref = _firestore
        .collection('users')
        .doc(uid)
        .collection('attempts')
        .doc(roundId);

    // Source.server is essential: a cached local document cannot establish cloud verification.
    if (_simulateVerificationDenied && !_injectedDenialUsed) {
      _injectedDenialUsed = true;
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message:
            'Development fault injection denied the first verification read.',
      );
    }

    final snapshot = await ref.get(const GetOptions(source: Source.server));
    final data = snapshot.data();
    if (!snapshot.exists ||
        data == null ||
        data['schemaVersion'] != 1 ||
        data['variant'] != 'B' ||
        data['categoryId'] != 17 ||
        data['questionCount'] != 5 ||
        data['correctCount'] != correctCount ||
        data['submittedAt'] is! Timestamp ||
        snapshot.metadata.hasPendingWrites) {
      throw StateError(
        'The saved attempt could not be verified on the server.',
      );
    }
  }

  bool _matchesPayload(
    Map<String, dynamic> existing,
    Map<String, Object?> payload,
  ) {
    const comparedFields = <String>[
      'schemaVersion',
      'variant',
      'categoryId',
      'questionCount',
      'correctCount',
    ];
    return comparedFields.every((field) => existing[field] == payload[field]);
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message_board_vault_app/services/error_messages.dart';

void main() {
  test('Firestore permission errors point to deployed rules', () {
    final error = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );

    expect(
      firestoreErrorMessage(error, action: 'load your profile'),
      'You do not have permission to load your profile. '
      'Check the deployed Firestore rules.',
    );
  });

  test('Firestore availability errors still indicate a connection problem', () {
    final error = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unavailable',
    );

    expect(
      firestoreErrorMessage(error, action: 'load your profile'),
      'Check your internet connection and try again.',
    );
  });
}

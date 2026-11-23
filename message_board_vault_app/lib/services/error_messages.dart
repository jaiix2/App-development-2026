import 'package:firebase_auth/firebase_auth.dart';

String authErrorMessage(Object error) {
  if (error is! FirebaseAuthException) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.code) {
    case 'email-already-in-use':
      return 'Email already exists.';
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'weak-password':
      return 'Password must be at least 6 characters.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Email or password is incorrect.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'network-request-failed':
      return 'Check your internet connection and try again.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a moment and try again.';
    default:
      return 'Authentication failed. Please try again.';
  }
}

String firestoreErrorMessage(
  Object? error, {
  String action = 'complete this action',
}) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You do not have permission to $action. Check the deployed '
            'Firestore rules.';
      case 'unauthenticated':
        return 'Please sign in again to $action.';
      case 'network-request-failed':
      case 'unavailable':
        return 'Check your internet connection and try again.';
    }
  }
  return 'Could not $action. Please try again.';
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

class UserService {
  UserService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<AppUser?> getProfile(String uid) async {
    final snapshot = await _db.collection('users').doc(uid).get();
    if (!snapshot.exists) return null;
    final data = snapshot.data();
    if (data == null) {
      throw const FormatException('The user profile is incomplete.');
    }
    return AppUser.fromMap(data);
  }

  Stream<AppUser?> watchProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final data = snapshot.data();
      if (data == null) {
        throw const FormatException('The user profile is incomplete.');
      }
      return AppUser.fromMap(data);
    });
  }

  Future<void> createProfileIfMissing({
    required String uid,
    required String firstName,
    required String lastName,
    required String role,
  }) async {
    final reference = _db.collection('users').doc(uid);
    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(reference);
      if (existing.exists) return;
      transaction.set(reference, {
        'uid': uid,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'role': role.trim(),
        'registrationDateTime': FieldValue.serverTimestamp(),
      });
    });
  }
}

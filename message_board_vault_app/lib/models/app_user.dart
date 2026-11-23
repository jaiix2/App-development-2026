import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.registrationDateTime,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String role;
  final DateTime registrationDateTime;

  String get fullName => '$firstName $lastName';

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final uid = map['uid'];
    final firstName = map['firstName'];
    final lastName = map['lastName'];
    final role = map['role'];
    final registeredAt = map['registrationDateTime'];

    if (uid is! String ||
        uid.trim().isEmpty ||
        firstName is! String ||
        firstName.trim().isEmpty ||
        lastName is! String ||
        lastName.trim().isEmpty ||
        role is! String ||
        role.trim().isEmpty ||
        registeredAt is! Timestamp) {
      throw const FormatException('The user profile is incomplete.');
    }

    return AppUser(
      uid: uid,
      firstName: firstName,
      lastName: lastName,
      role: role,
      registrationDateTime: registeredAt.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'firstName': firstName,
    'lastName': lastName,
    'role': role,
    'registrationDateTime': Timestamp.fromDate(registrationDateTime),
  };
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message_board_vault_app/models/app_user.dart';
import 'package:message_board_vault_app/models/message.dart';

void main() {
  group('AppUser', () {
    test('round trips the required profile fields', () {
      final registeredAt = DateTime.utc(2026, 1, 2, 3, 4);
      final user = AppUser(
        uid: 'user-123',
        firstName: 'Ada',
        lastName: 'Lovelace',
        role: 'Student',
        registrationDateTime: registeredAt,
      );

      final restored = AppUser.fromMap(user.toMap());

      expect(restored.uid, 'user-123');
      expect(restored.fullName, 'Ada Lovelace');
      expect(restored.role, 'Student');
      expect(
        restored.registrationDateTime.isAtSameMomentAs(registeredAt),
        isTrue,
      );
    });

    test('rejects a profile missing required fields', () {
      expect(
        () => AppUser.fromMap({'uid': 'user-123'}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  test('Message parses timestamps and retains its document ID', () {
    final createdAt = DateTime.utc(2026, 1, 2, 3, 4);
    final editedAt = createdAt.add(const Duration(minutes: 5));

    final message = Message.fromMap('message-123', {
      'authorUid': 'user-123',
      'authorName': 'Ada Lovelace',
      'text': 'Hello, board!',
      'createdAt': Timestamp.fromDate(createdAt),
      'editedAt': Timestamp.fromDate(editedAt),
    });

    expect(message.id, 'message-123');
    expect(message.createdAt!.isAtSameMomentAs(createdAt), isTrue);
    expect(message.editedAt!.isAtSameMomentAs(editedAt), isTrue);
    expect(message.toMap()['text'], 'Hello, board!');
  });
}

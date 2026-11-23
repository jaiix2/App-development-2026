import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/message.dart';

class BoardService {
  BoardService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<void> postMessage({
    required String authorUid,
    required String authorName,
    required String text,
  }) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Message cannot be empty.');
    }
    await _db.collection('messages').add({
      'authorUid': authorUid,
      'authorName': authorName.trim(),
      'text': trimmedText,
      'createdAt': FieldValue.serverTimestamp(),
      'editedAt': null,
    });
  }

  Stream<List<Message>> messageBoard() {
    return _db
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => Message.fromMap(document.id, document.data()))
              .toList(growable: false),
        );
  }

  Future<void> editMessage({
    required String messageId,
    required String newText,
  }) async {
    final trimmedText = newText.trim();
    if (trimmedText.isEmpty) {
      throw ArgumentError.value(newText, 'newText', 'Message cannot be empty.');
    }
    await _db.collection('messages').doc(messageId).update({
      'text': trimmedText,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMessage({required String messageId}) {
    return _db.collection('messages').doc(messageId).delete();
  }
}

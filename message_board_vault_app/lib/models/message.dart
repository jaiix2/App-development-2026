import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  const Message({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
    required this.editedAt,
  });

  final String id;
  final String authorUid;
  final String authorName;
  final String text;
  final DateTime? createdAt;
  final DateTime? editedAt;

  factory Message.fromMap(String id, Map<String, dynamic> map) {
    final authorUid = map['authorUid'];
    final authorName = map['authorName'];
    final text = map['text'];
    if (authorUid is! String ||
        authorUid.trim().isEmpty ||
        authorName is! String ||
        authorName.trim().isEmpty ||
        text is! String ||
        text.trim().isEmpty) {
      throw const FormatException('A board message has invalid data.');
    }

    return Message(
      id: id,
      authorUid: authorUid,
      authorName: authorName,
      text: text,
      createdAt: _readDate(map['createdAt']),
      editedAt: _readDate(map['editedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'authorUid': authorUid,
    'authorName': authorName,
    'text': text,
    'createdAt': createdAt == null
        ? null
        : Timestamp.fromDate(createdAt!),
    'editedAt': editedAt == null ? null : Timestamp.fromDate(editedAt!),
  };

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

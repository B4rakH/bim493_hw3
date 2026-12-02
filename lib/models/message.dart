import 'package:cloud_firestore/cloud_firestore.dart';

/// A single chat message stored in the Firestore `messages` collection.
class Message {
  const Message({
    required this.id,
    required this.text,
    required this.sender,
    required this.tag,
    this.createdAt,
  });

  final String id;
  final String text;

  /// Nickname of the sender at the time the message was sent.
  final String sender;

  /// Random per-device tag (4 hex chars) that tells same-named users apart.
  final String tag;

  /// Server time of the message. Null for a just-sent message until the
  /// server confirms it (pending `FieldValue.serverTimestamp()`).
  final DateTime? createdAt;

  factory Message.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final createdAt = data['createdAt'];
    // Type checks instead of casts: one malformed document (e.g. edited in
    // the Firebase Console) must not break the whole message list.
    return Message(
      id: doc.id,
      text: _stringOrEmpty(data['text']),
      sender: _stringOrEmpty(data['sender']),
      tag: _stringOrEmpty(data['tag']),
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }

  static String _stringOrEmpty(Object? value) => value is String ? value : '';
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/message.dart';

/// Source of chat messages. Abstract so widget tests can use an in-memory fake.
abstract class MessageRepository {
  /// Live list of messages, newest first. Emits again on every change.
  Stream<List<Message>> watchMessages();

  /// Sends a message. The returned future completes when the server confirms
  /// the write, so the UI should not wait on it before clearing the input.
  Future<void> send({
    required String text,
    required String sender,
    required String tag,
  });
}

class FirestoreMessageRepository implements MessageRepository {
  FirestoreMessageRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const collectionName = 'messages';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _messages =>
      _firestore.collection(collectionName);

  @override
  Stream<List<Message>> watchMessages() {
    return _messages
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Message.fromDoc).toList());
  }

  @override
  Future<void> send({
    required String text,
    required String sender,
    required String tag,
  }) {
    return _messages.add({
      'text': text,
      'sender': sender,
      'tag': tag,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

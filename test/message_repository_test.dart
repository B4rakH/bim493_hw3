import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bim493_hw3/data/message_repository.dart';
import 'package:bim493_hw3/models/message.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreMessageRepository repository;

  CollectionReference<Map<String, dynamic>> messages() =>
      firestore.collection(FirestoreMessageRepository.collectionName);

  Future<void> addAt(String text, DateTime time) => messages().add({
    'text': text,
    'sender': 'Burak',
    'tag': '3f2a',
    'createdAt': Timestamp.fromDate(time),
  });

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestoreMessageRepository(firestore: firestore);
  });

  test('send writes exactly the fields the security rules allow', () async {
    await repository.send(text: 'Hello!', sender: 'Burak', tag: '3f2a');

    final docs = (await messages().get()).docs;
    expect(docs, hasLength(1));
    final data = docs.single.data();
    expect(data.keys, unorderedEquals(['text', 'sender', 'tag', 'createdAt']));
    expect(data['text'], 'Hello!');
    expect(data['sender'], 'Burak');
    expect(data['tag'], '3f2a');
    // FieldValue.serverTimestamp() becomes a real Timestamp on the server.
    expect(data['createdAt'], isA<Timestamp>());
  });

  test('watchMessages lists newest first by createdAt', () async {
    await addAt('middle', DateTime(2026, 12, 2, 14, 5));
    await addAt('oldest', DateTime(2026, 12, 2, 14, 0));
    await addAt('newest', DateTime(2026, 12, 2, 14, 10));

    final list = await repository.watchMessages().first;

    expect(list.map((m) => m.text), ['newest', 'middle', 'oldest']);
    expect(list.first.createdAt, DateTime(2026, 12, 2, 14, 10));
  });

  test('watchMessages emits again when another user sends', () async {
    final emissions = repository.watchMessages().take(2).toList();
    await Future<void>.delayed(Duration.zero); // first (empty) snapshot

    await repository.send(text: 'Hi from B', sender: 'Melih', tag: '9c3e');

    final lists = await emissions;
    expect(lists.first, isEmpty);
    expect(lists.last.single.text, 'Hi from B');
    expect(lists.last.single.sender, 'Melih');
  });

  group('Message.fromDoc', () {
    Future<Message> read(Map<String, dynamic> data) async {
      final ref = await messages().add(data);
      return Message.fromDoc(await ref.get());
    }

    test('reads all fields', () async {
      final message = await read({
        'text': 'Hello!',
        'sender': 'Burak',
        'tag': '3f2a',
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 2, 9, 5)),
      });
      expect(message.text, 'Hello!');
      expect(message.sender, 'Burak');
      expect(message.tag, '3f2a');
      expect(message.createdAt, DateTime(2026, 12, 2, 9, 5));
      expect(message.id, isNotEmpty);
    });

    test('missing fields become empty instead of crashing', () async {
      final message = await read({'text': 'only text'});
      expect(message.text, 'only text');
      expect(message.sender, '');
      expect(message.tag, '');
      expect(message.createdAt, isNull);
    });

    test('wrong field types become empty instead of crashing', () async {
      final message = await read({
        'text': 42,
        'sender': true,
        'tag': ['x'],
        'createdAt': 'yesterday',
      });
      expect(message.text, '');
      expect(message.sender, '');
      expect(message.tag, '');
      expect(message.createdAt, isNull);
    });
  });
}

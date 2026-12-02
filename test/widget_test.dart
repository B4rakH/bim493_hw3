import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bim493_hw3/data/message_repository.dart';
import 'package:bim493_hw3/data/profile_store.dart';
import 'package:bim493_hw3/main.dart';
import 'package:bim493_hw3/models/message.dart';
import 'package:bim493_hw3/screens/comment_page.dart';

class FakeProfileStore implements ProfileStore {
  String? nickname;
  bool failOnSave = false;

  @override
  Future<String?> getNickname() async => nickname;

  @override
  Future<void> setNickname(String value) async {
    if (failOnSave) throw Exception('disk full');
    nickname = value;
  }

  @override
  Future<String> getTag() async => '3f2a';
}

/// In-memory stand-in for Firestore: newest first, emits on every send.
class FakeMessageRepository implements MessageRepository {
  final List<Message> messages = [];
  final _changes = StreamController<List<Message>>.broadcast();

  /// Simulates a write the server has not confirmed yet (createdAt null).
  bool pending = false;
  bool failOnSend = false;

  /// How many of the next watchMessages() calls fail (like a listener error).
  int failingWatches = 0;

  @override
  Stream<List<Message>> watchMessages() async* {
    if (failingWatches > 0) {
      failingWatches--;
      throw Exception('unavailable');
    }
    yield List.of(messages);
    yield* _changes.stream;
  }

  @override
  Future<void> send({
    required String text,
    required String sender,
    required String tag,
  }) async {
    if (failOnSend) throw Exception('permission-denied');
    messages.insert(
      0,
      Message(
        id: '${messages.length}',
        text: text,
        sender: sender,
        tag: tag,
        createdAt: pending ? null : DateTime(2026, 12, 2, 14, 5),
      ),
    );
    _changes.add(List.of(messages));
  }
}

Future<void> pumpApp(
  WidgetTester tester, {
  FakeProfileStore? store,
  FakeMessageRepository? repository,
  String? nickname,
}) async {
  await tester.pumpWidget(
    CommentApp(
      profileStore: store ?? FakeProfileStore(),
      messageRepository: repository ?? FakeMessageRepository(),
      tag: '3f2a',
      initialNickname: nickname,
    ),
  );
  await tester.pump(); // let the message stream deliver its first list
}

Future<void> sendMessage(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('Send'));
  await tester.pump();
}

void main() {
  group('nickname', () {
    testWidgets('asks for a nickname, then saves it and continues', (
      tester,
    ) async {
      final store = FakeProfileStore();
      await pumpApp(tester, store: store);

      expect(find.text('Choose a nickname'), findsOneWidget);
      expect(find.text('Your device tag: #3f2a'), findsOneWidget);

      // Empty (whitespace-only) nickname is rejected.
      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(find.text('Continue'));
      await tester.pump();
      expect(find.text('Please enter a nickname'), findsOneWidget);
      expect(store.nickname, isNull);

      // Valid nickname is trimmed, saved, and the chat screen opens.
      await tester.enterText(find.byType(TextFormField), '  Burak  ');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(store.nickname, 'Burak');
      expect(find.text('Comment List'), findsOneWidget);
      expect(find.text('Enter a comment'), findsOneWidget);
    });

    testWidgets('skips the nickname screen when one is saved', (tester) async {
      await pumpApp(tester, nickname: 'Burak');

      expect(find.text('Choose a nickname'), findsNothing);
      expect(find.text('Comment List'), findsOneWidget);
    });

    testWidgets('shows a SnackBar and stays put when saving fails', (
      tester,
    ) async {
      await pumpApp(tester, store: FakeProfileStore()..failOnSave = true);

      await tester.enterText(find.byType(TextFormField), 'Burak');
      await tester.tap(find.text('Continue'));
      await tester.pump();

      expect(find.text('Could not save nickname'), findsOneWidget);
      expect(find.text('Choose a nickname'), findsOneWidget);
      // Button is enabled again so the user can retry.
      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNotNull);
    });

    testWidgets('edit button changes the nickname used for new messages', (
      tester,
    ) async {
      final store = FakeProfileStore()..nickname = 'Burak';
      await pumpApp(tester, store: store, nickname: 'Burak');
      await sendMessage(tester, 'Before rename');

      await tester.tap(find.byTooltip('Change nickname'));
      await tester.pumpAndSettle();
      // Pre-filled with the current nickname.
      expect(find.widgetWithText(TextFormField, 'Burak'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Melih');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(store.nickname, 'Melih');
      expect(find.text('Enter a comment'), findsOneWidget); // back on chat

      await sendMessage(tester, 'Hi');
      expect(find.text('Melih #3f2a · 14:05'), findsOneWidget);
      // The older message keeps the name it was sent with.
      expect(find.text('Burak #3f2a · 14:05'), findsOneWidget);
    });

    testWidgets('nickname counter and limit count like the rules (UTF-16)', (
      tester,
    ) async {
      await pumpApp(tester);
      const emoji = '😀'; // 1 visible character, 2 UTF-16 units

      await tester.enterText(find.byType(TextFormField), emoji * 15);
      await tester.pump();
      expect(find.text('30/30'), findsOneWidget);

      // One more unit would exceed the limit, so the input is refused.
      await tester.enterText(find.byType(TextFormField), '${emoji * 15}a');
      await tester.pump();
      expect(find.text('30/30'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pump();
      expect(find.textContaining('Max'), findsNothing);
    });
  });

  group('chat', () {
    testWidgets('sending adds the message and clears the input', (
      tester,
    ) async {
      final repository = FakeMessageRepository();
      await pumpApp(tester, repository: repository, nickname: 'Burak');

      await sendMessage(tester, '  Hello!  ');

      expect(repository.messages.single.text, 'Hello!');
      expect(find.text('Hello!'), findsOneWidget);
      expect(find.text('Burak #3f2a · 14:05'), findsOneWidget);
      expect(find.byIcon(Icons.comment), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, isEmpty);
    });

    testWidgets('keyboard submit sends, like Week08 onSubmitted', (
      tester,
    ) async {
      final repository = FakeMessageRepository();
      await pumpApp(tester, repository: repository, nickname: 'Burak');

      await tester.enterText(find.byType(TextField), 'Via enter');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(find.text('Via enter'), findsOneWidget);
      // Field keeps focus so the next message can be typed right away.
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isTrue);
    });

    testWidgets('blank input is ignored', (tester) async {
      final repository = FakeMessageRepository();
      await pumpApp(tester, repository: repository, nickname: 'Burak');

      await sendMessage(tester, '   ');

      expect(repository.messages, isEmpty);
    });

    testWidgets('too-long message is rejected with a SnackBar', (tester) async {
      final repository = FakeMessageRepository();
      await pumpApp(tester, repository: repository, nickname: 'Burak');

      await sendMessage(tester, 'a' * (maxMessageLength + 1));

      expect(repository.messages, isEmpty);
      expect(find.textContaining('Message is too long'), findsOneWidget);
    });

    testWidgets('newest message is at the bottom', (tester) async {
      await pumpApp(tester, nickname: 'Burak');

      await sendMessage(tester, 'first');
      await sendMessage(tester, 'second');

      final firstY = tester.getCenter(find.text('first')).dy;
      final secondY = tester.getCenter(find.text('second')).dy;
      expect(secondY, greaterThan(firstY));
    });

    testWidgets('unconfirmed message shows "sending…"', (tester) async {
      await pumpApp(
        tester,
        repository: FakeMessageRepository()..pending = true,
        nickname: 'Burak',
      );

      await sendMessage(tester, 'Hello!');

      expect(find.text('Burak #3f2a · sending…'), findsOneWidget);
    });

    testWidgets('failed send shows a SnackBar', (tester) async {
      await pumpApp(
        tester,
        repository: FakeMessageRepository()..failOnSend = true,
        nickname: 'Burak',
      );

      await sendMessage(tester, 'Hello!');

      expect(find.text('Message could not be sent'), findsOneWidget);
      // The text is given back so the user does not have to retype it.
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'Hello!');
    });

    testWidgets('repeated errors replace the SnackBar instead of queuing', (
      tester,
    ) async {
      await pumpApp(tester, nickname: 'Burak');

      await sendMessage(tester, 'a' * (maxMessageLength + 1));
      await sendMessage(tester, 'a' * (maxMessageLength + 1));
      // A SnackBar shows for 4 s (+ enter/exit animations). Replaced: gone
      // by ~5 s. Queued: the second one would still be visible at 7 s.
      for (var i = 0; i < 70; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.textContaining('Message is too long'), findsNothing);
    });

    testWidgets('load error offers Retry, which reconnects', (tester) async {
      await pumpApp(
        tester,
        repository: FakeMessageRepository()..failingWatches = 1,
        nickname: 'Burak',
      );
      await tester.pump();
      expect(find.text('Could not load messages'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Could not load messages'), findsNothing);
      expect(find.text('Enter a comment'), findsOneWidget);
      await sendMessage(tester, 'Back online');
      expect(find.text('Back online'), findsOneWidget);
    });
  });

  testWidgets('startup error screen shows the error', (tester) async {
    await tester.pumpWidget(StartupErrorApp(error: Exception('no network')));

    expect(find.textContaining('Could not start the app.'), findsOneWidget);
    expect(find.textContaining('no network'), findsOneWidget);
  });

  test('validateNickname enforces 1-30 trimmed characters', () {
    expect(validateNickname(''), isNotNull);
    expect(validateNickname('   '), isNotNull);
    expect(validateNickname('a' * 31), isNotNull);
    expect(validateNickname('a' * 30), isNull);
    expect(validateNickname('  Burak  '), isNull);
  });

  test('subtitleFor pads the time to HH:mm', () {
    final message = Message(
      id: '1',
      text: 'x',
      sender: 'Burak',
      tag: '3f2a',
      createdAt: DateTime(2026, 12, 2, 9, 5),
    );
    expect(subtitleFor(message), 'Burak #3f2a · 09:05');
  });
}

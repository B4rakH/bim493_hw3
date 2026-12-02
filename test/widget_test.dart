import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bim493_hw3/data/profile_store.dart';
import 'package:bim493_hw3/main.dart';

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

void main() {
  testWidgets('asks for a nickname, then saves it and continues', (
    tester,
  ) async {
    final store = FakeProfileStore();
    await tester.pumpWidget(CommentApp(profileStore: store, tag: '3f2a'));

    expect(find.text('Choose a nickname'), findsOneWidget);
    expect(find.text('Your device tag: #3f2a'), findsOneWidget);

    // Empty (whitespace-only) nickname is rejected.
    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Please enter a nickname'), findsOneWidget);
    expect(store.nickname, isNull);

    // Valid nickname is trimmed, saved, and the app moves on.
    await tester.enterText(find.byType(TextFormField), '  Burak  ');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(store.nickname, 'Burak');
    expect(find.text('Hello, Burak #3f2a'), findsOneWidget);
  });

  testWidgets('skips the nickname screen when one is saved', (tester) async {
    await tester.pumpWidget(
      CommentApp(
        profileStore: FakeProfileStore(),
        tag: '3f2a',
        initialNickname: 'Burak',
      ),
    );

    expect(find.text('Choose a nickname'), findsNothing);
    expect(find.text('Comment List'), findsOneWidget);
  });

  testWidgets('shows a SnackBar and stays put when saving fails', (
    tester,
  ) async {
    final store = FakeProfileStore()..failOnSave = true;
    await tester.pumpWidget(CommentApp(profileStore: store, tag: '3f2a'));

    await tester.enterText(find.byType(TextFormField), 'Burak');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.text('Could not save nickname'), findsOneWidget);
    expect(find.text('Choose a nickname'), findsOneWidget);
    // Button is enabled again so the user can retry.
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNotNull);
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
}

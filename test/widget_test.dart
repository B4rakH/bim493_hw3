import 'package:flutter_test/flutter_test.dart';

import 'package:bim493_hw3/main.dart';

void main() {
  testWidgets('App starts with the Comment List title', (tester) async {
    await tester.pumpWidget(const CommentApp());

    expect(find.text('Comment List'), findsOneWidget);
  });
}

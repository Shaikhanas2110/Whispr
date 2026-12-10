import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whispr/shared/widgets/w_avatar.dart';

void main() {
  testWidgets('WAvatar renders the pseudonym initials', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WAvatar(pseudonym: 'anon', colorIndex: 0),
        ),
      ),
    );

    expect(find.text('AN'), findsOneWidget);
  });
}

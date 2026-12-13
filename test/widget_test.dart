import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/main.dart';

void main() {
  testWidgets('Home opens both journal screens', (tester) async {
    await tester.pumpWidget(const MentalZenApp());

    expect(find.text('New Entry'), findsOneWidget);
    expect(find.text('Journal History'), findsOneWidget);

    await tester.tap(find.text('New Entry'));
    await tester.pumpAndSettle();

    expect(find.text('Pick a mood'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Save Entry'),
      100,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Save Entry'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Journal History'));
    await tester.pumpAndSettle();

    expect(
      find.text('Sign in to view your journal.'),
      findsOneWidget,
    );
  });
}
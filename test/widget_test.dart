import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/main.dart';

void main() {
  testWidgets('Home opens both journal screens', (tester) async {
    await tester.pumpWidget(const MentalZenApp());

    await tester.tap(find.text('New Entry'));
    await tester.pumpAndSettle();
    expect(find.text('The journal form will go here.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Journal History'));
    await tester.pumpAndSettle();
    expect(find.text('Saved entries will appear here.'), findsOneWidget);
  });
}

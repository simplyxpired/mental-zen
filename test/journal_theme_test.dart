import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/new_entry_screen.dart';

void main() {
  test('An exam entry gets the School theme', () {
    final theme = suggestJournalTheme('I have an exam after class.');
    expect(theme?.name, 'School');
  });

  test('An entry with no matching words gets no theme', () {
    expect(suggestJournalTheme('I took a walk outside.'), isNull);
  });
}
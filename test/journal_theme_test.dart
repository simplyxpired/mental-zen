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

  test('Compare theme suggestions with an always-School baseline', () {
    const examples = <(String, String?)>[
      ('I have an exam after class.', 'School'),
      ('I finished my homework.', 'School'),
      ('I felt tired and went to bed.', 'Sleep'),
      ('I went to a party with friends.', 'Social'),
      ('I took a walk outside.', null),
      ('I was awake until sunrise.', 'Sleep'),
    ];

    var themeCorrect = 0;
    var baselineCorrect = 0;

    for (final (entry, expectedTheme) in examples) {
      if (suggestJournalTheme(entry)?.name == expectedTheme) {
        themeCorrect++;
      }

      if (expectedTheme == 'School') {
        baselineCorrect++;
      }
    }

    expect(themeCorrect, 5);
    expect(baselineCorrect, 2);
    expect(suggestJournalTheme('I was awake until sunrise.'), isNull);
  });
}
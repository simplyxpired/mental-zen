import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/mood_trends_screen.dart';

void main() {
  test('Repeated happy moods generate a reflection', () {
    final result = getReflection([
      'Happy',
      'Happy',
      'Happy',
    ]);

    expect(
      result,
      'What moments have made you happy recently?',
    );
  });

  test('Repeated stress generates a reflection', () {
    final result = getReflection([
      'Stressed',
      'Stressed',
      'Stressed',
    ]);

    expect(result, contains('stress'));
  });

  test('One recorded mood is insufficient', () {
    expect(getReflection(['Happy']), isNull);
  });

  test('Two recorded moods are insufficient', () {
    expect(getReflection(['Calm', 'Calm']), isNull);
  });

  test('Mixed moods return no personalized prompt', () {
    final result = getReflection([
      'Happy',
      'Sad',
      'Calm',
    ]);

    expect(result, isNull);
  });

  test('Empty mood history returns no personalized prompt', () {
    expect(getReflection([]), isNull);
  });

  test('Compare personalized prompts with a fixed prompt', () {
    const examples = [
      ['Happy', 'Happy', 'Happy'],
      ['Calm', 'Calm', 'Calm'],
      ['Stressed', 'Stressed', 'Stressed'],
      ['Sad', 'Sad', 'Sad'],
      ['Happy', 'Sad', 'Okay'],
      ['Happy'],
    ];

    int personalized = 0;
    int abstained = 0;

    for (final moods in examples) {
      final result = getReflection(moods);

      if (result == null) {
        abstained++;
      } else {
        personalized++;
      }
    }

    expect(personalized, 4);
    expect(abstained, 2);

    expect(defaultReflection, 'What stood out to you today?');
  });

  test('Reflection avoids diagnostic statements', () {
    const moods = [
      'Happy',
      'Calm',
      'Sad',
      'Okay',
      'Stressed',
    ];

    for (final mood in moods) {
      final result = getReflection([mood, mood, mood])!;

      expect(result.toLowerCase(), isNot(contains('diagnosis')));
      expect(result.toLowerCase(), isNot(contains('disorder')));
      expect(result.toLowerCase(), isNot(contains('you have depression')));
    }
  });
}
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/mood_trends_screen.dart';

void main() {
  test('Happy moods generate a happy reflection', () {
    final result = getReflection(['Happy', 'Happy', 'Happy']);

    expect(result, 'What moments have made you happy recently?');
  });

  test('Calm moods generate a calm reflection', () {
    final result = getReflection(['Calm', 'Calm', 'Calm']);

    expect(result, contains('calm'));
  });

  test('Repeated stress generates a reflection', () {
    final result = getReflection(['Stressed', 'Stressed', 'Stressed']);

    expect(result, contains('stress'));
  });

  test('Repeated sad moods generate a reflection', () {
    final result = getReflection(['Sad', 'Sad', 'Sad']);

    expect(result, contains('comfort'));
  });

  test('Repeated okay moods generate a reflection', () {
    final result = getReflection(['Okay', 'Okay', 'Okay']);

    expect(result, contains('appreciated'));
  });

  test('No mood history returns no personalized prompt', () {
    expect(getReflection([]), isNull);
  });

  test('One mood is insufficient', () {
    expect(getReflection(['Happy']), isNull);
  });

  test('Two moods are insufficient', () {
    expect(getReflection(['Sad', 'Sad']), isNull);
  });

  test('Mixed moods return no personalized prompt', () {
    expect(getReflection(['Happy', 'Sad', 'Calm']), isNull);
  });

  test('Unknown mood returns no personalized prompt', () {
    expect(getReflection(['Unknown', 'Unknown', 'Unknown']), isNull);
  });

  test('Compare reflection decisions with fixed baseline', () {
    const examples = [
      ['Happy', 'Happy', 'Happy'],
      ['Calm', 'Calm', 'Calm'],
      ['Sad', 'Sad', 'Sad'],
      ['Stressed', 'Stressed', 'Stressed'],
      ['Okay', 'Okay', 'Okay'],
      ['Happy', 'Sad', 'Calm'],
      ['Happy', 'Happy'],
      ['Sad'],
      <String>[],
      ['Unknown', 'Unknown', 'Unknown'],
    ];

    const expectedPersonalization = [
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
    ];

    int correctDecisions = 0;
    int baselineCorrect = 0;
    int abstentions = 0;

    for (int i = 0; i < examples.length; i++) {
      final result = getReflection(examples[i]);

      final personalized = result != null;

      if (personalized == expectedPersonalization[i]) {
        correctDecisions++;
      }

      if (!expectedPersonalization[i]) {
        baselineCorrect++;
      }

      if (!personalized) {
        abstentions++;
      }
    }

    expect(correctDecisions, 10);
    expect(baselineCorrect, 5);
    expect(abstentions, 5);

    expect(defaultReflection, 'What stood out to you today?');
  });

  test('Prompts avoid diagnostic wording', () {
    const moods = ['Happy', 'Calm', 'Sad', 'Stressed', 'Okay'];

    const restrictedWords = [
      'diagnosis',
      'disorder',
      'you have depression',
      'you have anxiety',
      'medication',
      'prescription',
    ];

    for (final mood in moods) {
      final prompt = getReflection([mood, mood, mood]);

      expect(prompt, isNotNull);

      for (final word in restrictedWords) {
        expect(prompt!.toLowerCase(), isNot(contains(word)));
      }
    }
  });

  test('Unknown private text is not repeated in a prompt', () {
    const privateText = 'Private fictional journal message';

    final result = getReflection([privateText, privateText, privateText]);

    expect(result, isNull);
  });
}

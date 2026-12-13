import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'weekly_goal.dart';

const defaultReflection = 'What stood out to you today?';

String? getReflection(List<String> moods) {
  if (moods.length < 3) {
    return null;
  }

  final recent = moods.take(3).toList();

  if (!recent.every((mood) => mood == recent.first)) {
    return null;
  }

  switch (recent.first) {
    case 'Happy':
      return 'What moments have made you happy recently?';

    case 'Calm':
      return 'What has helped you feel calm lately?';

    case 'Sad':
      return 'What has brought you comfort recently?';

    case 'Stressed':
      return 'What has helped you take a break from stress lately?';

    case 'Okay':
      return 'What is one small thing you appreciated recently?';

    default:
      return null;
  }
}

String getDateKey(DateTime date) {
  return date.toIso8601String().substring(0, 10);
}

class MoodTrendsScreen extends StatefulWidget {
  final String userId;

  const MoodTrendsScreen({super.key, required this.userId});

  @override
  State<MoodTrendsScreen> createState() => _MoodTrendsScreenState();
}

class _MoodTrendsScreenState extends State<MoodTrendsScreen> {
  final moods = ['Happy', 'Calm', 'Okay', 'Sad', 'Stressed'];

  late final Stream<QuerySnapshot<Map<String, dynamic>>> entries;

  bool showReflection = true;

  @override
  void initState() {
    super.initState();

    entries = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .collection('entries')
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mood Trends')),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: entries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load mood history.'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final documents = snapshot.data!.docs;

          final dailyMoods = <String, String>{};

          for (final document in documents) {
            final data = document.data();

            final timestamp = data['createdAt'];
            final mood = data['mood'];

            if (timestamp is! Timestamp || !moods.contains(mood)) {
              continue;
            }

            final date = timestamp.toDate().toLocal();
            final dateKey = getDateKey(date);

            dailyMoods.putIfAbsent(dateKey, () => mood as String);
          }

          final today = DateTime.now();

          final weeklyMoods = <String>[];
          final weekDates = <DateTime>[];

          for (int i = 0; i < 7; i++) {
            final date = DateTime(today.year, today.month, today.day - i);

            weekDates.add(date);

            final mood = dailyMoods[getDateKey(date)];

            if (mood != null) {
              weeklyMoods.add(mood);
            }
          }

          final moodCounts = <String, int>{};

          for (final mood in moods) {
            moodCounts[mood] = 0;
          }

          for (final mood in weeklyMoods) {
            moodCounts[mood] = moodCounts[mood]! + 1;
          }

          final recordedDays = weeklyMoods.length;
          final missingDays = 7 - recordedDays;

          final reflection = getReflection(weeklyMoods);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Your last 7 days',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              Text('Days recorded: $recordedDays of 7'),

              Text('Missing days: $missingDays'),

              if (snapshot.data!.metadata.isFromCache)
                const Text(
                  'Showing saved device data. Some entries may be missing.',
                ),

              const SizedBox(height: 15),

              WeeklyGoal(userId: widget.userId, completedDays: recordedDays),

              const SizedBox(height: 15),

              Card(
                child: Column(
                  children: [
                    for (final date in weekDates)
                      ListTile(
                        leading: const Icon(
                          Icons.calendar_today,
                          color: Colors.teal,
                        ),

                        title: Text(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(date),
                        ),

                        trailing: Text(
                          dailyMoods[getDateKey(date)] ?? 'No entry',
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Weekly Mood Breakdown',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              if (recordedDays < 3)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Record moods on at least 3 different days '
                      'to see your weekly breakdown.',
                    ),
                  ),
                )
              else
                for (final mood in moods)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$mood: ${moodCounts[mood]} of '
                          '$recordedDays recorded days',
                        ),

                        const SizedBox(height: 6),

                        LinearProgressIndicator(
                          value: moodCounts[mood]! / recordedDays,
                          minHeight: 12,
                          color: Colors.teal,
                          backgroundColor: Colors.teal.shade50,
                        ),
                      ],
                    ),
                  ),

              const SizedBox(height: 15),

              SwitchListTile(
                title: const Text('Personalized reflections'),

                subtitle: const Text(
                  'Use your recent mood selections on this screen.',
                ),

                value: showReflection,

                onChanged: (value) {
                  setState(() {
                    showReflection = value;
                  });
                },
              ),

              Card(
                color: Colors.teal.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.teal),

                      const SizedBox(height: 10),

                      Text(
                        showReflection && reflection != null
                            ? 'Personalized Reflection'
                            : 'General Reflection',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        showReflection
                            ? reflection ?? defaultReflection
                            : defaultReflection,
                        style: const TextStyle(fontSize: 16),
                      ),

                      const SizedBox(height: 12),

                      if (showReflection && reflection != null)
                        Text(
                          'Your last three recorded days had '
                          'the same mood: ${weeklyMoods.first}.',
                        )
                      else if (showReflection)
                        const Text(
                          'There is not enough consistent mood '
                          'data for a personalized prompt.',
                        )
                      else
                        const Text('Personalized reflections are off.'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'About these results',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              const Text(
                'Only your latest mood for each local calendar day '
                'is included. Missing days are excluded. '
                'A few entries may not represent your overall mood.',
              ),

              const SizedBox(height: 10),

              const Text(
                'These rule-based reflections are for personal '
                'journaling only. They do not provide a medical '
                'diagnosis or professional advice.',
              ),

              const SizedBox(height: 10),

              const Text(
                'Reflection suggestions use mood labels on your '
                'device. Your journal text is not analyzed by '
                'this feature.',
              ),

              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}

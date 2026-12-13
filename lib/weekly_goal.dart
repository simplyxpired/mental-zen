import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'notification_service.dart';

class WeeklyGoal extends StatefulWidget {
  final String userId;
  final int completedDays;

  const WeeklyGoal({
    super.key,
    required this.userId,
    required this.completedDays,
  });

  @override
  State<WeeklyGoal> createState() => _WeeklyGoalState();
}

class _WeeklyGoalState extends State<WeeklyGoal> {
  final notificationService = NotificationService();

  int goal = 3;
  int percentage = 0;

  String message = '';
  String source = '';

  bool loading = true;

  int requestNumber = 0;

  @override
  void initState() {
    super.initState();
    checkGoal();
  }

  @override
  void didUpdateWidget(WeeklyGoal oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.completedDays != widget.completedDays ||
        oldWidget.userId != widget.userId) {
      checkGoal();
    }
  }

  Future<void> checkGoal() async {
    final currentRequest = ++requestNumber;

    setState(() {
      loading = true;
    });

    int weeklyGoal = 3;

    try {
      final settings = await notificationService.loadSettings(widget.userId);

      final savedGoal = settings?['goal'];

      if (savedGoal is int && savedGoal >= 1 && savedGoal <= 7) {
        weeklyGoal = savedGoal;
      }
    } catch (_) {
      if (!mounted || currentRequest != requestNumber) return;

      setState(() {
        loading = false;
        source = 'Settings unavailable';
        message = 'Could not load your weekly goal.';
        percentage = 0;
      });

      return;
    }

    if (!mounted || currentRequest != requestNumber) return;

    final days = widget.completedDays;

    int progress;
    String result;
    String calculationSource;

    try {
      if (!kDebugMode) {
        throw StateError('Using local calculation.');
      }

      final functions = FirebaseFunctions.instance;

      functions.useFunctionsEmulator('10.0.2.2', 5001);

      final function = functions.httpsCallable('checkWeeklyGoal');

      final response = await function
          .call({'goal': weeklyGoal, 'completedDays': days})
          .timeout(const Duration(seconds: 8));

      final data = response.data;

      progress = data['percentage'] as int;
      result = data['message'] as String;

      calculationSource = 'Firebase Functions Emulator';
    } catch (_) {
      // Calculate progress on the device if Firebase is unavailable.
      progress = ((days / weeklyGoal) * 100).round().clamp(0, 100).toInt();

      final remaining = weeklyGoal - days;

      if (remaining <= 0) {
        result = 'You reached your weekly goal!';
      } else if (remaining == 1) {
        result = 'One more day to reach your goal.';
      } else {
        result = '$remaining more days to reach your goal.';
      }

      calculationSource = 'Calculated on device';
    }

    if (!mounted || currentRequest != requestNumber) return;

    setState(() {
      goal = weeklyGoal;
      percentage = progress;
      message = result;
      source = calculationSource;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Journal Goal',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            if (loading)
              const Center(child: CircularProgressIndicator())
            else ...[
              if (source != 'Settings unavailable') ...[
                Text('${widget.completedDays} of $goal days completed'),

                const SizedBox(height: 10),

                LinearProgressIndicator(
                  value: percentage / 100,
                  minHeight: 12,
                  color: Colors.teal,
                  backgroundColor: Colors.teal.shade50,
                ),

                const SizedBox(height: 10),

                Text('$percentage% completed'),
              ],

              const SizedBox(height: 10),

              Text(message),

              const SizedBox(height: 10),

              Text(
                source,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),

              TextButton.icon(
                onPressed: checkGoal,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

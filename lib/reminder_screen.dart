import 'package:flutter/material.dart';

import 'notification_service.dart';

class ReminderScreen extends StatefulWidget {
  final String userId;

  const ReminderScreen({
    super.key,
    required this.userId,
  });

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  final service = NotificationService();

  bool enabled = false;
  bool loading = true;
  bool saving = false;

  int goal = 3;

  TimeOfDay reminderTime = const TimeOfDay(
    hour: 18,
    minute: 0,
  );

  TimeOfDay quietStart = const TimeOfDay(
    hour: 22,
    minute: 0,
  );

  TimeOfDay quietEnd = const TimeOfDay(
    hour: 8,
    minute: 0,
  );

  String message = '';

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  int getMinutes(TimeOfDay time) {
    return time.hour * 60 + time.minute;
  }

  TimeOfDay getTime(int minutes) {
    return TimeOfDay(
      hour: minutes ~/ 60,
      minute: minutes % 60,
    );
  }

  Future<void> loadSettings() async {
    try {
      await service.initialize();

      final settings = await service.loadSettings(widget.userId);

      if (!mounted) return;

      if (settings != null) {
        enabled = settings['enabled'];
        goal = settings['goal'];

        reminderTime = getTime(settings['time']);
        quietStart = getTime(settings['quietStart']);
        quietEnd = getTime(settings['quietEnd']);
      }
    } catch (_) {
      message = 'Could not load reminder settings.';
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> selectTime(String option) async {
    TimeOfDay current = reminderTime;

    if (option == 'start') {
      current = quietStart;
    }

    if (option == 'end') {
      current = quietEnd;
    }

    final selected = await showTimePicker(
      context: context,
      initialTime: current,
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (option == 'reminder') {
        reminderTime = selected;
      } else if (option == 'start') {
        quietStart = selected;
      } else {
        quietEnd = selected;
      }

      message = '';
    });
  }

  Future<void> saveSettings() async {
    if (saving) return;

    setState(() {
      saving = true;
      message = '';
    });

    try {
      final time = getMinutes(reminderTime);
      final start = getMinutes(quietStart);
      final end = getMinutes(quietEnd);

      final quiet = service.isQuietTime(time, start, end);

      if (enabled && !quiet) {
        final allowed = await service.requestPermission();

        if (!allowed) {
          await service.cancelReminder();
          enabled = false;

          message = 'Notifications are disabled in Android settings.';
        }
      }

      await service.saveSettings(widget.userId, {
        'enabled': enabled,
        'time': time,
        'quietStart': start,
        'quietEnd': end,
        'goal': goal,
      });

      await service.restoreReminder(widget.userId);

      if (enabled && quiet) {
        message = 'Reminder skipped because it falls within quiet hours.';
      } else if (enabled) {
        if (!mounted) return;

        message = 'Daily reminder scheduled for '
            '${reminderTime.format(context)}.';
      } else if (message.isEmpty) {
        message = 'Reminders turned off.';
      }
    } catch (_) {
      message = 'Could not finish scheduling. Please try again.';
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: Colors.teal,
                  size: 65,
                ),

                const SizedBox(height: 15),

                const Text(
                  'Journal Reminders',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                SwitchListTile(
                  title: const Text('Enable reminders'),
                  value: enabled,
                  onChanged: saving
                      ? null
                      : (value) {
                          setState(() {
                            enabled = value;
                            message = '';
                          });
                        },
                ),

                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Reminder time'),
                  trailing: Text(reminderTime.format(context)),
                  onTap: saving
                      ? null
                      : () => selectTime('reminder'),
                ),

                const Divider(),

                const Text(
                  'Quiet Hours',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                ListTile(
                  title: const Text('Start'),
                  trailing: Text(quietStart.format(context)),
                  onTap: saving
                      ? null
                      : () => selectTime('start'),
                ),

                ListTile(
                  title: const Text('End'),
                  trailing: Text(quietEnd.format(context)),
                  onTap: saving
                      ? null
                      : () => selectTime('end'),
                ),

                const Text(
                  'Reminder times during quiet hours are skipped. '
                  'Matching start and end times disable quiet hours.',
                ),

                const Divider(height: 30),

                const Text(
                  'Weekly Goal',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text('Journal $goal days per week'),

                Slider(
                  min: 1,
                  max: 7,
                  divisions: 6,
                  value: goal.toDouble(),
                  label: '$goal days',
                  onChanged: saving
                      ? null
                      : (value) {
                          setState(() {
                            goal = value.round();
                          });
                        },
                ),

                const Text(
                  'One scheduled reminder per day. '
                  'Android may delay delivery to save battery.',
                ),

                const SizedBox(height: 20),

                FilledButton(
                  onPressed: saving ? null : saveSettings,
                  child: Text(
                    saving ? 'Saving...' : 'Save Settings',
                  ),
                ),

                const SizedBox(height: 15),

                Text(
                  message,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
    );
  }
}
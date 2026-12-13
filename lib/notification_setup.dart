import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'notification_service.dart';

class NotificationSetup extends StatefulWidget {
  final Widget child;
  final String userId;

  const NotificationSetup({
    super.key,
    required this.child,
    required this.userId,
  });

  @override
  State<NotificationSetup> createState() => _NotificationSetupState();
}

class _NotificationSetupState extends State<NotificationSetup> {
  final service = NotificationService();
  final storage = const FlutterSecureStorage();

  StreamSubscription<RemoteMessage>? listener;

  bool checkingMessage = false;

  String get lastReminderKey => 'last_reminder_${widget.userId}';

  @override
  void initState() {
    super.initState();

    setup();

    listener = FirebaseMessaging.onMessage.listen((message) {
      showMessage();
    });
  }

  Future<void> setup() async {
    try {
      await service.initialize();

      if (!mounted) return;

      await service.restoreReminder(widget.userId);
    } catch (_) {
      debugPrint('Could not restore reminders.');
    }
  }

  Future<void> showMessage() async {
    if (checkingMessage) return;

    checkingMessage = true;

    try {
      final settings = await service.loadSettings(widget.userId);

      if (settings == null || settings['enabled'] != true) {
        debugPrint('Reminder skipped: notifications disabled.');
        return;
      }

      final now = DateTime.now();

      final currentTime = now.hour * 60 + now.minute;

      final today = now.toIso8601String().substring(0, 10);

      final quiet = service.isQuietTime(
        currentTime,
        settings['quietStart'],
        settings['quietEnd'],
      );

      if (quiet) {
        debugPrint('Reminder skipped: quiet hours.');
        return;
      }

      final lastReminder = await storage.read(key: lastReminderKey);

      if (lastReminder == today) {
        debugPrint('Reminder skipped: daily message limit reached.');
        return;
      }

      if (!mounted) return;

      await storage.write(key: lastReminderKey, value: today);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Take a moment to check in with yourself.'),
        ),
      );

      debugPrint('Foreground reminder displayed.');
    } catch (_) {
      debugPrint('Could not process reminder.');
    } finally {
      checkingMessage = false;
    }
  }

  @override
  void dispose() {
    listener?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

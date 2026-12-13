import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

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
  State<NotificationSetup> createState() =>
      _NotificationSetupState();
}

class _NotificationSetupState extends State<NotificationSetup> {
  final service = NotificationService();

  StreamSubscription<RemoteMessage>? listener;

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
    try {
      final settings = await service.loadSettings(widget.userId);

      if (settings == null || settings['enabled'] != true) {
        return;
      }

      final now = DateTime.now();
      final time = now.hour * 60 + now.minute;

      if (service.isQuietTime(
        time,
        settings['quietStart'],
        settings['quietEnd'],
      )) {
        return;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mental Zen received a check-in message.'),
        ),
      );
    } catch (_) {
      debugPrint('Could not display message.');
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
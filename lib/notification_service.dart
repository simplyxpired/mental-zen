import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final storage = const FlutterSecureStorage();

  static final notifications = FlutterLocalNotificationsPlugin();

  static const reminderId = 100;
  static const cloudMessageId = 200;

  static StreamSubscription<RemoteMessage>? _messageSubscription;

  Future<void> initialize() async {
    tz.initializeTimeZones();

    final zone = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(tz.getLocation(zone.identifier));

    const android = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: android);

    await notifications.initialize(settings);

    await _messageSubscription?.cancel();

    _messageSubscription =
        FirebaseMessaging.onMessage.listen((message) async {
      debugPrint('Firebase Cloud Message received');

      final notification = message.notification;

      if (notification == null) {
        return;
      }

      const androidDetails = AndroidNotificationDetails(
        'cloud_messages',
        'Cloud Messages',
        channelDescription: 'Mental Zen push notifications',
        importance: Importance.high,
        priority: Priority.high,
      );

      const details = NotificationDetails(
        android: androidDetails,
      );

      try {
        await notifications.show(
          cloudMessageId,
          notification.title ?? 'Mental Zen',
          notification.body ?? 'Time to check in.',
          details,
        );
      } catch (e) {
        debugPrint('Notification display error: $e');
      }
    });
  }

  Future<bool> requestPermission() async {
    final messaging = FirebaseMessaging.instance;

    final permission = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (permission.authorizationStatus !=
        AuthorizationStatus.authorized) {
      debugPrint('Notification permission denied');
      return false;
    }

    StreamSubscription<String>? registration;

    try {
      if (kDebugMode) {
        registration = messaging.onRegistered.listen(
          (id) {
            debugPrint('FCM Installation ID: $id');
            debugPrint('Firebase Cloud Messaging registered');
          },
          onError: (Object error) {
            debugPrint('FCM registration error: $error');
          },
        );
      }

      await messaging.register();

      debugPrint('FCM registration request completed');
    } catch (e, stackTrace) {
      debugPrint('Firebase Messaging error: $e');

      if (kDebugMode) {
        debugPrintStack(stackTrace: stackTrace);
      }
    } finally {
      if (registration != null) {
        final listener = registration;

        Timer(const Duration(seconds: 30), () {
          listener.cancel();
        });
      }
    }

    return true;
  }

  bool isQuietTime(int time, int start, int end) {
    if (start == end) {
      return false;
    }

    if (start < end) {
      return time >= start && time < end;
    }

    return time >= start || time < end;
  }

  Future<void> scheduleReminder(TimeOfDay time) async {
    final now = tz.TZDateTime.now(tz.local);

    var nextReminder = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (!nextReminder.isAfter(now)) {
      nextReminder = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        time.hour,
        time.minute,
      );
    }

    const androidDetails = AndroidNotificationDetails(
      'journal_reminders',
      'Journal Reminders',
      channelDescription: 'Daily Mental Zen reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const details = NotificationDetails(
      android: androidDetails,
    );

    await notifications.zonedSchedule(
      reminderId,
      'Mental Zen',
      'Take a moment to check in with yourself.',
      nextReminder,
      details,
      androidScheduleMode:
          AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelReminder() async {
    await notifications.cancel(reminderId);
  }

  Future<void> saveSettings(
    String userId,
    Map<String, dynamic> settings,
  ) async {
    await storage.write(
      key: 'reminders_$userId',
      value: jsonEncode(settings),
    );
  }

  Future<Map<String, dynamic>?> loadSettings(
    String userId,
  ) async {
    final saved = await storage.read(
      key: 'reminders_$userId',
    );

    if (saved == null) {
      return null;
    }

    return jsonDecode(saved) as Map<String, dynamic>;
  }

  Future<void> restoreReminder(String userId) async {
    final settings = await loadSettings(userId);

    await cancelReminder();

    if (settings == null || settings['enabled'] != true) {
      return;
    }

    final int time = settings['time'];
    final int start = settings['quietStart'];
    final int end = settings['quietEnd'];

    if (isQuietTime(time, start, end)) {
      return;
    }

    await scheduleReminder(
      TimeOfDay(
        hour: time ~/ 60,
        minute: time % 60,
      ),
    );
  }
}
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/tr.dart';

/// Phone notifications that ask the farmer to scan a spot again. They are set
/// on the phone itself, so they work without internet.
class Reminders {
  /// Replaced in tests.
  static Reminders instance = Reminders();

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  /// Called with the scan's id when a reminder is tapped while the app runs.
  void Function(String scanId)? onTap;

  Future<void> _setUp() => _ready ??= _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_reminder'),
          iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (response) {
          if (response.payload case final id?) onTap?.call(id);
        },
      );

  static int _number(String scanId) =>
      (int.tryParse(scanId) ?? scanId.hashCode) % 0x7fffffff;

  /// Returns false if the phone will not show the notification.
  Future<bool> schedule(String scanId, DateTime when, String text) async {
    try {
      await _setUp();
      final allowed = await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          await _plugin
              .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
      await _plugin.zonedSchedule(
        _number(scanId),
        tr('Check your padi again'),
        text,
        tz.TZDateTime.from(when, tz.UTC), // A moment, so any zone will do.
        NotificationDetails(
          android: AndroidNotificationDetails('follow_up', tr('Check again'),
              channelDescription: tr('Reminders to scan the same spot again')),
          iOS: const DarwinNotificationDetails(),
        ),
        // Exact alarms need a permission that a reminder doesn't justify.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: scanId,
      );
      return allowed;
    } catch (e) {
      debugPrint('Could not set the reminder: $e');
      return false;
    }
  }

  Future<void> cancel(String scanId) async {
    try {
      await _setUp();
      await _plugin.cancel(_number(scanId));
    } catch (e) {
      debugPrint('Could not cancel the reminder: $e');
    }
  }

  /// The scan of the reminder that opened the app, once.
  Future<String?> takeLaunchScan() async {
    if (_launchTaken) return null;
    _launchTaken = true;
    try {
      await _setUp();
      final launch = await _plugin.getNotificationAppLaunchDetails();
      return launch?.didNotificationLaunchApp ?? false
          ? launch?.notificationResponse?.payload
          : null;
    } catch (e) {
      debugPrint('Could not read the reminder: $e');
      return null;
    }
  }

  bool _launchTaken = false;
}

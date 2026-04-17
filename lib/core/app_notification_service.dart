import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class AppNotificationService {
  AppNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _mainChannel =
      AndroidNotificationChannel(
        'church_sms_main_channel',
        'Church SMS Notifications',
        description:
            'Main notifications for SMS, schedules, backups, and replies',
        importance: Importance.high,
      );

  static Future<void> init() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_mainChannel);
  }

  static Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'church_sms_main_channel',
      'Church SMS Notifications',
      channelDescription:
          'Main notifications for SMS, schedules, backups, and replies',
      importance: Importance.high,
      priority: Priority.high,
    );

    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(id, title, body, details);
  }

  static Future<void> showIncomingSms({
    required String from,
    required String message,
  }) async {
    await show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'New SMS from $from',
      body: message,
    );
  }

  static Future<void> showAutoReplySent({required String to}) async {
    await show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Auto Reply Sent',
      body: 'Reply sent to $to successfully.',
    );
  }

  static Future<void> showScheduledSmsSent({required String to}) async {
    await show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Scheduled SMS Sent',
      body: 'Scheduled SMS sent to $to.',
    );
  }

  static Future<void> showForwardingComplete({required String target}) async {
    await show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Forwarding Complete',
      body: 'SMS forwarded successfully to $target.',
    );
  }

  static Future<void> showBackupSuccess() async {
    await show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Backup Complete',
      body: 'Your Google Drive backup was completed successfully.',
    );
  }

  static Future<void> showBackupFailed() async {
    await show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Backup Failed',
      body: 'Google Drive backup failed. Please try again.',
    );
  }

  static Future<void> showCallRejected({required String from}) async {
    await show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Call Rejected',
      body: 'Incoming call from $from was rejected.',
    );
  }
}

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_boxes.dart';

class CallRejectSyncService {
  static Future<void> syncAll() async {
    final prefs = await SharedPreferences.getInstance();

    final blockedNumbers = AppBoxes.blockedNumbersBox.values
        .map((e) => e.toString())
        .toList();

    final rejectHistory = AppBoxes.rejectHistoryBox.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    await prefs.setString('flutter.blocked_numbers_json', jsonEncode(blockedNumbers));
    await prefs.setString('flutter.reject_history_json', jsonEncode(rejectHistory));

    await prefs.setBool(
      'flutter.call_reject_enabled',
      AppBoxes.settingsBox.get('call_reject_enabled', defaultValue: false),
    );

    await prefs.setBool(
      'flutter.reject_auto_sms_enabled',
      AppBoxes.settingsBox.get('reject_auto_sms_enabled', defaultValue: false),
    );

    await prefs.setString(
      'flutter.reject_auto_sms_message',
      AppBoxes.settingsBox.get(
        'reject_auto_sms_message',
        defaultValue: 'Sorry, we are unavailable right now. Please send SMS.',
      ),
    );
  }
}

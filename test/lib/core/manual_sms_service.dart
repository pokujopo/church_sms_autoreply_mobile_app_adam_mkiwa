import 'package:another_telephony/telephony.dart';

import 'app_boxes.dart';

class ManualSmsService {
  static final Telephony telephony = Telephony.instance;

  static Future<void> send({
    required String to,
    required String message,
  }) async {
    await telephony.sendSms(to: to, message: message);

    await AppBoxes.logsBox.add({
      'phone': to,
      'message': message,
      'reply': '',
      'type': 'manual_sms_sent',
      'time': DateTime.now().toIso8601String(),
    });
  }
}

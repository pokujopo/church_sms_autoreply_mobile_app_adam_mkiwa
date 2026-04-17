import 'package:another_telephony/telephony.dart';

import 'app_boxes.dart';

class ForwardingService {
  static final Telephony telephony = Telephony.instance;

  static Future<void> processIncomingMessage({
    required String fromPhone,
    required String message,
  }) async {
    final text = message.trim().toLowerCase();

    for (int i = 0; i < AppBoxes.forwardRulesBox.length; i++) {
      final raw = AppBoxes.forwardRulesBox.getAt(i);
      if (raw == null) continue;

      final rule = Map<String, dynamic>.from(raw);
      final isActive = rule['is_active'] ?? false;
      if (!isActive) continue;

      final keyword = (rule['keyword'] ?? '').toString().trim().toLowerCase();
      final numbers = (rule['numbers'] as List?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList() ??
          [];

      if (keyword.isEmpty || numbers.isEmpty) continue;
      if (!text.contains(keyword)) continue;

      for (final target in numbers) {
        try {
          await telephony.sendSms(
            to: target,
            message: 'Forwarded SMS from $fromPhone:\n$message',
          );

          await AppBoxes.logsBox.add({
            'phone': target,
            'message': message,
            'reply': '',
            'type': 'forwarded_sms_sent',
            'source_phone': fromPhone,
            'keyword': keyword,
            'time': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          await AppBoxes.logsBox.add({
            'phone': target,
            'message': message,
            'reply': '',
            'type': 'forwarded_sms_failed',
            'source_phone': fromPhone,
            'keyword': keyword,
            'error': e.toString(),
            'time': DateTime.now().toIso8601String(),
          });
        }
      }
    }
  }
}

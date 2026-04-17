import 'package:another_telephony/telephony.dart';

import 'app_boxes.dart';
import 'auto_reply_service.dart';
import 'contact_service.dart';
import 'forwarding_service.dart';

class SmsListenerService {
  static final Telephony telephony = Telephony.instance;

  static Future<void> init() async {
    final granted = await telephony.requestPhoneAndSmsPermissions;
    if (granted != true) return;

    telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) async {
        final phone = message.address ?? 'Unknown';
        final body = message.body ?? '';

        await ContactService.addOrUpdateContact(
          phone: phone,
          category: ContactService.findByPhone(phone) == null ? 'guest' : (ContactService.findByPhone(phone)?['category'] ?? 'guest').toString(),
          isAllowed: ContactService.findByPhone(phone)?['is_allowed'] ?? true,
          name: ContactService.findByPhone(phone)?['name']?.toString(),
        );

        await AppBoxes.logsBox.add({
          'phone': phone,
          'message': body,
          'reply': '',
          'type': 'incoming_sms',
          'time': DateTime.now().toIso8601String(),
        });

        await ForwardingService.processIncomingMessage(
          fromPhone: phone,
          message: body,
        );

        if (!ContactService.isAllowedSender(phone)) {
          await AppBoxes.logsBox.add({
            'phone': phone,
            'message': body,
            'reply': '',
            'type': 'guest_blocked',
            'time': DateTime.now().toIso8601String(),
          });
          return;
        }

        final replyMessage = AutoReplyService.findReplyForMessage(body);
        if (replyMessage == null) return;

        final canReply = AutoReplyService.canReplyToNumber(phone);
        if (!canReply) {
          await AppBoxes.logsBox.add({
            'phone': phone,
            'message': body,
            'reply': replyMessage,
            'type': 'auto_reply_blocked_cooldown',
            'time': DateTime.now().toIso8601String(),
          });
          return;
        }

        try {
          await telephony.sendSms(to: phone, message: replyMessage);
          await AppBoxes.logsBox.add({
            'phone': phone,
            'message': body,
            'reply': replyMessage,
            'type': 'auto_reply_sent',
            'time': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          await AppBoxes.logsBox.add({
            'phone': phone,
            'message': body,
            'reply': replyMessage,
            'type': 'auto_reply_failed',
            'error': e.toString(),
            'time': DateTime.now().toIso8601String(),
          });
        }
      },
      listenInBackground: false,
    );
  }
}

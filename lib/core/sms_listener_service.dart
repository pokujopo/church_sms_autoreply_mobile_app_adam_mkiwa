import 'package:another_telephony/telephony.dart';
import 'package:church_sms_auto_reply/core/app_notification_service.dart';

import 'auto_reply_service.dart';
import 'contact_service.dart';
import 'forwarding_service.dart';
import 'log_service.dart';

class SmsListenerService {
  static final Telephony telephony = Telephony.instance;

  static Future<void> init() async {
    final granted = await telephony.requestPhoneAndSmsPermissions;
    if (granted != true) return;

    telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) async {
        final phone = message.address ?? 'Unknown';
        final body = message.body ?? '';
        final existingContact = ContactService.findByPhone(phone);

        await ContactService.addOrUpdateContact(
          phone: phone,
          category: existingContact == null
              ? 'guest'
              : (existingContact['category'] ?? 'guest').toString(),
          isAllowed: existingContact?['is_allowed'] ?? true,
          name: existingContact?['name']?.toString(),
        );

        await AppNotificationService.showIncomingSms(
          from: phone,
          message: body,
        );

        await LogService.add({
          'phone': phone,
          'message': body,
          'reply': '',
          'type': 'incoming_sms',
        });

        await ForwardingService.processIncomingMessage(
          fromPhone: phone,
          message: body,
        );

        if (!ContactService.isAllowedSender(phone)) {
          await LogService.add({
            'phone': phone,
            'message': body,
            'reply': '',
            'type': 'guest_blocked',
          });
          return;
        }

        final replyMessage = AutoReplyService.findReplyForMessage(body);
        if (replyMessage == null) return;

        final canReply = AutoReplyService.canReplyToNumber(phone);
        if (!canReply) {
          await LogService.add({
            'phone': phone,
            'message': body,
            'reply': replyMessage,
            'type': 'auto_reply_blocked_cooldown',
          });
          return;
        }

        try {
          await telephony.sendSms(to: phone, message: replyMessage);

          await LogService.add({
            'phone': phone,
            'message': body,
            'reply': replyMessage,
            'type': 'auto_reply_sent',
          });

          await AppNotificationService.showAutoReplySent(to: phone);
        } catch (e) {
          await LogService.add({
            'phone': phone,
            'message': body,
            'reply': replyMessage,
            'type': 'auto_reply_failed',
            'error': e.toString(),
          });

          await AppNotificationService.show(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: 'Auto Reply Failed',
            body: 'Failed to send auto reply to $phone.',
          );
        }
      },
      listenInBackground: false,
    );
  }
}

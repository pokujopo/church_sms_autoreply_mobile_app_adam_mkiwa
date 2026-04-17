import 'package:another_telephony/telephony.dart';
import 'package:church_sms_auto_reply/core/app_notification_service.dart';

import 'app_boxes.dart';
//import 'backup_sync_service.dart';
import 'log_service.dart';
import 'template_service.dart';

class ScheduleEngineService {
  static final Telephony telephony = Telephony.instance;

  static Future<void> processDueSchedules() async {
    final box = AppBoxes.schedulesBox;
    final now = DateTime.now();

    for (int i = 0; i < box.length; i++) {
      final raw = box.getAt(i);
      if (raw == null) continue;

      final item = Map<String, dynamic>.from(raw);
      final isActive = item['is_active'] ?? false;
      final status = (item['status'] ?? 'pending').toString();
      final repeatType = (item['repeat_type'] ?? 'once').toString();
      final phone = (item['phone'] ?? '').toString().trim();
      var message = (item['message'] ?? '').toString().trim();
      final templateName = (item['template_name'] ?? '').toString().trim();
      if (templateName.isNotEmpty) {
        message = TemplateService.contentByName(templateName) ?? message;
      }
      final dateRaw = (item['date'] ?? '').toString().trim();
      final timeRaw = (item['time'] ?? '').toString().trim();

      if (!isActive) continue;
      if (status == 'sent' && repeatType == 'once') continue;
      if (phone.isEmpty ||
          message.isEmpty ||
          dateRaw.isEmpty ||
          timeRaw.isEmpty) {
        continue;
      }

      final dueAt = _parseScheduleDateTime(dateRaw, timeRaw);
      if (dueAt == null) continue;

      if (!now.isBefore(dueAt)) {
        await _sendScheduledSms(index: i, item: item, dueAt: dueAt);
      }
    }
  }

  static DateTime? _parseScheduleDateTime(String dateRaw, String timeRaw) {
    final date = DateTime.tryParse(dateRaw);
    if (date == null) return null;
    final parts = timeRaw.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  static Future<void> _sendScheduledSms({
    required int index,
    required Map<String, dynamic> item,
    required DateTime dueAt,
  }) async {
    final phone = item['phone'].toString();
    final message = item['message'].toString();
    final repeatType = (item['repeat_type'] ?? 'once').toString();

    try {
      await telephony.sendSms(to: phone, message: message);
      item['status'] = 'sent';
      item['last_sent_at'] = DateTime.now().toIso8601String();

      if (repeatType == 'once') {
        item['is_active'] = false;
      } else {
        final nextDate = _nextRepeatDate(dueAt, repeatType);
        item['date'] = DateTime(
          nextDate.year,
          nextDate.month,
          nextDate.day,
        ).toIso8601String();
        item['time'] =
            '${nextDate.hour.toString().padLeft(2, '0')}:${nextDate.minute.toString().padLeft(2, '0')}';
        item['status'] = 'pending';
      }

      await AppBoxes.schedulesBox.putAt(index, item);

      await LogService.add({
        'phone': phone,
        'message': message,
        'reply': '',
        'type': 'scheduled_sms_sent',
      });

      await AppNotificationService.showScheduledSmsSent(to: phone);

      //await BackupSyncService.autoBackupNow();
    } catch (e) {
      item['status'] = 'failed';
      item['last_error'] = e.toString();
      await AppBoxes.schedulesBox.putAt(index, item);

      await LogService.add({
        'phone': phone,
        'message': message,
        'reply': '',
        'type': 'scheduled_sms_failed',
        'error': e.toString(),
      });

      await AppNotificationService.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: 'Scheduled SMS Failed',
        body: 'Failed to send scheduled SMS to $phone.',
      );

      //await BackupSyncService.autoBackupNow();
    }
  }

  static DateTime _nextRepeatDate(DateTime current, String repeatType) {
    switch (repeatType) {
      case 'daily':
        return current.add(const Duration(days: 1));
      case 'weekly':
        return current.add(const Duration(days: 7));
      case 'monthly':
        return DateTime(
          current.year,
          current.month + 1,
          current.day,
          current.hour,
          current.minute,
        );
      default:
        return current;
    }
  }
}

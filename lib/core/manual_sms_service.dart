import 'package:another_telephony/telephony.dart';

//import 'backup_sync_service.dart';
import 'contact_service.dart';
import 'log_service.dart';

class ManualSmsService {
  static final Telephony telephony = Telephony.instance;

  static Future<void> send({
    required String to,
    required String message,
  }) async {
    final phone = to.trim();
    final text = message.trim();
    if (phone.isEmpty || text.isEmpty)
      throw Exception('Phone or message empty');

    await telephony.sendSms(to: phone, message: text);

    await LogService.add({
      'phone': phone,
      'message': text,
      'reply': '',
      'type': 'manual_sms_sent',
    });
    // await BackupSyncService.autoBackupNow();
  }

  static List<Map<String, dynamic>> conversation(String phone) {
    final target = phone.trim();
    final items = LogService.all()
        .where((item) => (item['phone'] ?? '').toString().trim() == target)
        .toList();
    items.sort(
      (a, b) =>
          (a['time'] ?? '').toString().compareTo((b['time'] ?? '').toString()),
    );
    return items;
  }

  static List<Map<String, dynamic>> conversationThreads() {
    final Map<String, Map<String, dynamic>> threads = {};
    for (final original in LogService.all()) {
      final item = Map<String, dynamic>.from(original);
      final phone = (item['phone'] ?? '').toString().trim();
      if (phone.isEmpty) continue;
      final namedContact = ContactService.findByPhone(phone);
      item['display_name'] = (namedContact?['name'] ?? '').toString();
      final existing = threads[phone];
      if (existing == null ||
          (item['time'] ?? '').toString().compareTo(
                (existing['time'] ?? '').toString(),
              ) >
              0) {
        threads[phone] = item;
      }
    }
    final list = threads.values.toList();
    list.sort(
      (a, b) =>
          (b['time'] ?? '').toString().compareTo((a['time'] ?? '').toString()),
    );
    return list;
  }
}

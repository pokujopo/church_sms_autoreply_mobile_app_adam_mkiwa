import 'package:another_telephony/telephony.dart';
import 'package:church_sms_auto_reply/core/app_notification_service.dart';

import 'app_boxes.dart';
//import 'backup_sync_service.dart';
import 'log_service.dart';
import 'template_service.dart';

class ForwardingService {
  static final Telephony telephony = Telephony.instance;

  static List<Map<String, dynamic>> allGroups() {
    return AppBoxes.groupsBox.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static List<Map<String, dynamic>> allRules() {
    return AppBoxes.forwardRulesBox.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> createOrUpdateGroup({
    required String name,
    required List<String> numbers,
  }) async {
    final groupName = name.trim();
    final members = numbers
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (groupName.isEmpty || members.isEmpty) return;
    int? existingIndex;
    for (int i = 0; i < AppBoxes.groupsBox.length; i++) {
      final raw = AppBoxes.groupsBox.getAt(i);
      if (raw == null) continue;
      final item = Map<String, dynamic>.from(raw);
      if ((item['name'] ?? '').toString().toLowerCase() ==
          groupName.toLowerCase()) {
        existingIndex = i;
        break;
      }
    }
    final payload = <String, dynamic>{
      'name': groupName,
      'numbers': members,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (existingIndex == null) {
      payload['created_at'] = DateTime.now().toIso8601String();
      await AppBoxes.groupsBox.add(payload);
    } else {
      final old = Map<String, dynamic>.from(
        AppBoxes.groupsBox.getAt(existingIndex),
      );
      payload['created_at'] =
          old['created_at'] ?? DateTime.now().toIso8601String();
      await AppBoxes.groupsBox.putAt(existingIndex, payload);
    }
    //await BackupSyncService.autoBackupNow();
  }

  static Future<void> deleteGroupByName(String name) async {
    final target = name.trim().toLowerCase();
    for (int i = 0; i < AppBoxes.groupsBox.length; i++) {
      final raw = AppBoxes.groupsBox.getAt(i);
      if (raw == null) continue;
      final item = Map<String, dynamic>.from(raw);
      if ((item['name'] ?? '').toString().toLowerCase() == target) {
        await AppBoxes.groupsBox.deleteAt(i);
        // await BackupSyncService.autoBackupNow();
        return;
      }
    }
  }

  static Future<void> saveKeywordGroupRule({
    required String keyword,
    required String groupName,
    String templateName = '',
    bool isActive = true,
  }) async {
    final cleanKeyword = keyword.trim().toLowerCase();
    final cleanGroup = groupName.trim();
    if (cleanKeyword.isEmpty || cleanGroup.isEmpty) return;

    int? existingIndex;
    for (int i = 0; i < AppBoxes.forwardRulesBox.length; i++) {
      final raw = AppBoxes.forwardRulesBox.getAt(i);
      if (raw == null) continue;
      final item = Map<String, dynamic>.from(raw);
      if ((item['keyword'] ?? '').toString().trim().toLowerCase() ==
          cleanKeyword) {
        existingIndex = i;
        break;
      }
    }

    final payload = {
      'keyword': cleanKeyword,
      'group_name': cleanGroup,
      'template_name': templateName.trim(),
      'numbers': <String>[],
      'is_active': isActive,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (existingIndex == null) {
      payload['created_at'] = DateTime.now().toIso8601String();
      await AppBoxes.forwardRulesBox.add(payload);
    } else {
      final old = Map<String, dynamic>.from(
        AppBoxes.forwardRulesBox.getAt(existingIndex),
      );
      payload['created_at'] =
          old['created_at'] ?? DateTime.now().toIso8601String();
      await AppBoxes.forwardRulesBox.putAt(existingIndex, payload);
    }
    //await BackupSyncService.autoBackupNow();
  }

  static Future<void> deleteRuleAt(int index) async {
    await AppBoxes.forwardRulesBox.deleteAt(index);
    // await BackupSyncService.autoBackupNow();
  }

  static Future<void> toggleRuleAt(int index, bool value) async {
    final raw = AppBoxes.forwardRulesBox.getAt(index);
    if (raw == null) return;
    final item = Map<String, dynamic>.from(raw);
    item['is_active'] = value;
    item['updated_at'] = DateTime.now().toIso8601String();
    await AppBoxes.forwardRulesBox.putAt(index, item);
    //await BackupSyncService.autoBackupNow();
  }

  static Future<void> sendToNumbers({
    required List<String> numbers,
    required String message,
    String? groupName,
  }) async {
    final text = message.trim();
    if (text.isEmpty) return;

    final uniqueNumbers = numbers
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    int successCount = 0;
    int failCount = 0;

    for (final target in uniqueNumbers) {
      try {
        await telephony.sendSms(to: target, message: text);
        successCount++;

        await LogService.add({
          'phone': target,
          'message': text,
          'reply': '',
          'type': groupName == null ? 'forwarded_sms_sent' : 'group_sms_sent',
          'group_name': groupName ?? '',
        });
      } catch (e) {
        failCount++;

        await LogService.add({
          'phone': target,
          'message': text,
          'reply': '',
          'type': groupName == null
              ? 'forwarded_sms_failed'
              : 'group_sms_failed',
          'group_name': groupName ?? '',
          'error': e.toString(),
        });
      }
    }

    if (successCount > 0) {
      await AppNotificationService.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: groupName == null ? 'Forwarding Complete' : 'Group SMS Sent',
        body: groupName == null
            ? 'SMS forwarded to $successCount contact(s).'
            : 'Group "$groupName" message sent to $successCount member(s).',
      );
    }

    if (failCount > 0) {
      await AppNotificationService.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000 + 1,
        title: 'Forwarding Warning',
        body: '$failCount message(s) failed to send.',
      );
    }

    //await BackupSyncService.autoBackupNow();
  }

  static Future<void> sendToGroup({
    required String groupName,
    required String message,
    String templateName = '',
  }) async {
    Map<String, dynamic>? group;
    for (final item in allGroups()) {
      if ((item['name'] ?? '').toString().toLowerCase() ==
          groupName.trim().toLowerCase()) {
        group = item;
        break;
      }
    }
    if (group == null) return;
    var finalMessage = message.trim();
    if (templateName.trim().isNotEmpty) {
      finalMessage =
          TemplateService.contentByName(templateName.trim()) ?? finalMessage;
    }
    final numbers =
        (group['numbers'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    await sendToNumbers(
      numbers: numbers,
      message: finalMessage,
      groupName: groupName,
    );
  }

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
      if (keyword.isEmpty || !text.contains(keyword)) continue;
      final groupName = (rule['group_name'] ?? '').toString().trim();
      final templateName = (rule['template_name'] ?? '').toString().trim();
      final numbers =
          (rule['numbers'] as List?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList() ??
          [];
      final forwarded = "Forwarded SMS from $fromPhone:\n$message";
      if (groupName.isNotEmpty) {
        await sendToGroup(
          groupName: groupName,
          message: forwarded,
          templateName: templateName,
        );
      } else if (numbers.isNotEmpty) {
        await sendToNumbers(numbers: numbers, message: forwarded);
      }
    }
  }
}

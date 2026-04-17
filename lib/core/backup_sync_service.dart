import 'dart:convert';

import 'app_boxes.dart';
import 'google_drive_backup_service.dart';

class BackupSyncService {
  static Map<String, dynamic> exportPayload() {
    return {
      'version': 3,
      'exported_at': DateTime.now().toIso8601String(),
      'keywords': AppBoxes.keywordsBox.values.toList(),
      'settings': AppBoxes.settingsBox.toMap(),
      'logs': AppBoxes.logsBox.values.toList(),
      'schedules': AppBoxes.schedulesBox.values.toList(),
      'blocked_numbers': AppBoxes.blockedNumbersBox.values.toList(),
      'reject_history': AppBoxes.rejectHistoryBox.values.toList(),
      'forward_rules': AppBoxes.forwardRulesBox.values.toList(),
      'contacts': AppBoxes.contactsBox.values.toList(),
      'groups': AppBoxes.groupsBox.values.toList(),
      'templates': AppBoxes.templatesBox.values.toList(),
    };
  }

  static String exportAsJson() => const JsonEncoder.withIndent('  ').convert(exportPayload());

  static Future<void> autoBackupNow() async {
    await AppBoxes.settingsBox.put('auto_backup_payload', exportPayload());
    await AppBoxes.settingsBox.put('auto_backup_json', exportAsJson());
    await AppBoxes.settingsBox.put('auto_backup_at', DateTime.now().toIso8601String());
    await AppBoxes.settingsBox.put('auto_backup_enabled', true);
    final googleEnabled = AppBoxes.settingsBox.get('google_drive_auto_backup', defaultValue: false) == true;
    await GoogleDriveBackupService.autoBackupIfEnabled(exportAsJson(), enabled: googleEnabled);
  }

  static Map<String, dynamic>? latestAutoBackupPayload() {
    final raw = AppBoxes.settingsBox.get('auto_backup_payload');
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  static String latestAutoBackupAt() {
    return (AppBoxes.settingsBox.get('auto_backup_at', defaultValue: '') ?? '').toString();
  }

  static Future<void> restoreLatestAutoBackup() async {
    final payload = latestAutoBackupPayload();
    if (payload == null) throw Exception('No automatic backup found');
    await _importMap(payload);
  }

  static Future<void> restoreFromGoogleDrive() async {
    final jsonText = await GoogleDriveBackupService.restoreJson();
    if (jsonText == null || jsonText.trim().isEmpty) throw Exception('No Google Drive backup found');
    await importFromJson(jsonText);
  }

  static Future<void> backupToGoogleDrive() async {
    await GoogleDriveBackupService.backupJson(exportAsJson());
    await AppBoxes.settingsBox.put('google_drive_last_backup_at', DateTime.now().toIso8601String());
  }

  static Future<void> importFromJson(String jsonText) async {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map) throw Exception('Invalid backup format');
    await _importMap(Map<String, dynamic>.from(decoded));
  }

  static Future<void> _importMap(Map<String, dynamic> data) async {
    await _replaceBox(AppBoxes.keywordsBox, data['keywords']);
    await _replaceSettings(data['settings']);
    await _replaceBox(AppBoxes.logsBox, data['logs']);
    await _replaceBox(AppBoxes.schedulesBox, data['schedules']);
    await _replaceBox(AppBoxes.blockedNumbersBox, data['blocked_numbers']);
    await _replaceBox(AppBoxes.rejectHistoryBox, data['reject_history']);
    await _replaceBox(AppBoxes.forwardRulesBox, data['forward_rules']);
    await _replaceBox(AppBoxes.contactsBox, data['contacts']);
    await _replaceBox(AppBoxes.groupsBox, data['groups']);
    await _replaceBox(AppBoxes.templatesBox, data['templates']);
    await autoBackupNow();
  }

  static Future<void> _replaceSettings(dynamic raw) async {
    final oldPayload = AppBoxes.settingsBox.get('auto_backup_payload');
    final oldJson = AppBoxes.settingsBox.get('auto_backup_json');
    final oldAt = AppBoxes.settingsBox.get('auto_backup_at');
    await AppBoxes.settingsBox.clear();
    if (raw is Map) {
      for (final entry in raw.entries) {
        await AppBoxes.settingsBox.put(entry.key.toString(), entry.value);
      }
    }
    if (oldPayload != null) await AppBoxes.settingsBox.put('auto_backup_payload', oldPayload);
    if (oldJson != null) await AppBoxes.settingsBox.put('auto_backup_json', oldJson);
    if (oldAt != null) await AppBoxes.settingsBox.put('auto_backup_at', oldAt);
  }

  static Future<void> _replaceBox(dynamic box, dynamic raw) async {
    await box.clear();
    if (raw is List) {
      for (final item in raw) {
        await box.add(item);
      }
    }
  }
}

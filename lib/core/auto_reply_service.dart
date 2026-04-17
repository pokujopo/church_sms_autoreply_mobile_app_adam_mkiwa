import 'app_boxes.dart';
import 'template_service.dart';

class AutoReplyService {
  static String? findReplyForMessage(String incomingMessage) {
    final settingsBox = AppBoxes.settingsBox;
    final keywordsBox = AppBoxes.keywordsBox;
    final bool autoReplyEnabled = settingsBox.get('auto_reply_enabled', defaultValue: false);
    if (!autoReplyEnabled) return null;

    final text = incomingMessage.trim().toLowerCase();
    final templateReply = TemplateService.findByKeyword(text);
    if (templateReply != null) return templateReply;

    for (int i = 0; i < keywordsBox.length; i++) {
      final raw = keywordsBox.getAt(i);
      if (raw == null) continue;
      final item = Map<String, dynamic>.from(raw);
      final bool isActive = item['is_active'] ?? false;
      if (!isActive) continue;

      final keyword = (item['keyword'] ?? '').toString().trim().toLowerCase();
      final matchType = (item['match_type'] ?? 'contains').toString();
      final templateName = (item['template_name'] ?? '').toString().trim();
      String reply = (item['reply'] ?? '').toString().trim();
      if (templateName.isNotEmpty) {
        reply = TemplateService.contentByName(templateName) ?? reply;
      }
      if (keyword.isEmpty || reply.isEmpty) continue;
      if (matchType == 'exact' && text == keyword) return reply;
      if (matchType != 'exact' && text.contains(keyword)) return reply;
    }

    final fallbackEnabled = settingsBox.get('fallback_reply_enabled', defaultValue: true);
    if (!fallbackEnabled) return null;
    final fallbackMessage = settingsBox.get('default_reply_message', defaultValue: 'Thank you for contacting the church.');
    return fallbackMessage.toString().trim().isEmpty ? null : fallbackMessage.toString().trim();
  }

  static bool canReplyToNumber(String phone) {
    final settingsBox = AppBoxes.settingsBox;
    final cooldownMinutes = settingsBox.get('cooldown_minutes', defaultValue: 5) as int;
    final now = DateTime.now();
    for (final item in AppBoxes.logsBox.values.toList().reversed) {
      final raw = Map<String, dynamic>.from(item);
      if ((raw['phone'] ?? '') != phone) continue;
      if ((raw['type'] ?? '') != 'auto_reply_sent') continue;
      final sentTime = DateTime.tryParse((raw['time'] ?? '').toString());
      if (sentTime == null) continue;
      return now.difference(sentTime).inMinutes >= cooldownMinutes;
    }
    return true;
  }
}

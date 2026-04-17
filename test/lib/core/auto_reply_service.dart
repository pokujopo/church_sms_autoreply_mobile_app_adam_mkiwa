import 'app_boxes.dart';

class AutoReplyService {
  static String? findReplyForMessage(String incomingMessage) {
    final settingsBox = AppBoxes.settingsBox;
    final keywordsBox = AppBoxes.keywordsBox;

    final bool autoReplyEnabled =
        settingsBox.get('auto_reply_enabled', defaultValue: false);

    if (!autoReplyEnabled) return null;

    final text = incomingMessage.trim().toLowerCase();

    for (int i = 0; i < keywordsBox.length; i++) {
      final raw = keywordsBox.getAt(i);
      if (raw == null) continue;

      final item = Map<String, dynamic>.from(raw);
      final bool isActive = item['is_active'] ?? false;
      if (!isActive) continue;

      final keyword = (item['keyword'] ?? '').toString().trim().toLowerCase();
      final reply = (item['reply'] ?? '').toString().trim();
      final matchType = (item['match_type'] ?? 'contains').toString();

      if (keyword.isEmpty || reply.isEmpty) continue;

      if (matchType == 'exact' && text == keyword) return reply;
      if (matchType != 'exact' && text.contains(keyword)) return reply;
    }

    final fallbackEnabled =
        settingsBox.get('fallback_reply_enabled', defaultValue: true);

    if (!fallbackEnabled) return null;

    final fallbackMessage = settingsBox.get(
      'default_reply_message',
      defaultValue: 'Thank you for contacting the church.',
    );

    return fallbackMessage.toString().trim().isEmpty
        ? null
        : fallbackMessage.toString().trim();
  }

  static bool canReplyToNumber(String phone) {
    final settingsBox = AppBoxes.settingsBox;
    final logsBox = AppBoxes.logsBox;
    final cooldownMinutes =
        settingsBox.get('cooldown_minutes', defaultValue: 5) as int;

    final now = DateTime.now();

    for (int i = logsBox.length - 1; i >= 0; i--) {
      final raw = logsBox.getAt(i);
      if (raw == null) continue;
      final item = Map<String, dynamic>.from(raw);

      if ((item['phone'] ?? '') != phone) continue;
      if ((item['type'] ?? '') != 'auto_reply_sent') continue;

      final sentTime = DateTime.tryParse((item['time'] ?? '').toString());
      if (sentTime == null) continue;

      if (now.difference(sentTime).inMinutes < cooldownMinutes) {
        return false;
      }

      return true;
    }

    return true;
  }
}

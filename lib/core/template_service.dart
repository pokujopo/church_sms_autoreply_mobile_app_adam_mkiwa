import 'app_boxes.dart';

class TemplateService {
  static List<Map<String, dynamic>> all() {
    final items = AppBoxes.templatesBox.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    items.sort((a, b) => ((a['name'] ?? '').toString()).toLowerCase().compareTo(((b['name'] ?? '').toString()).toLowerCase()));
    return items;
  }

  static List<String> names() => all().map((e) => (e['name'] ?? '').toString()).where((e) => e.trim().isNotEmpty).toList();

  static Map<String, dynamic>? findByName(String name) {
    final target = name.trim().toLowerCase();
    if (target.isEmpty) return null;
    for (final item in all()) {
      if (((item['name'] ?? '').toString().trim().toLowerCase()) == target) return item;
    }
    return null;
  }

  static String? contentByName(String name) {
    final item = findByName(name);
    final content = (item?['content'] ?? '').toString().trim();
    return content.isEmpty ? null : content;
  }

  static Future<void> save({
    required String name,
    required String content,
    String keyword = '',
    bool isActive = true,
  }) async {
    final trimmedName = name.trim();
    final trimmedContent = content.trim();
    final trimmedKeyword = keyword.trim();
    if (trimmedName.isEmpty || trimmedContent.isEmpty) return;

    int? existingIndex;
    for (int i = 0; i < AppBoxes.templatesBox.length; i++) {
      final raw = AppBoxes.templatesBox.getAt(i);
      if (raw == null) continue;
      final item = Map<String, dynamic>.from(raw);
      if ((item['name'] ?? '').toString().toLowerCase() == trimmedName.toLowerCase()) {
        existingIndex = i;
        break;
      }
    }

    final payload = {
      'name': trimmedName,
      'content': trimmedContent,
      'keyword': trimmedKeyword,
      'is_active': isActive,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (existingIndex == null) {
      await AppBoxes.templatesBox.add({...payload, 'created_at': DateTime.now().toIso8601String()});
    } else {
      final old = Map<String, dynamic>.from(AppBoxes.templatesBox.getAt(existingIndex));
      await AppBoxes.templatesBox.putAt(existingIndex, {...payload, 'created_at': old['created_at'] ?? DateTime.now().toIso8601String()});
    }
  }

  static Future<void> deleteAt(int index) => AppBoxes.templatesBox.deleteAt(index);

  static String? findByKeyword(String message) {
    final text = message.trim().toLowerCase();
    for (final raw in AppBoxes.templatesBox.values) {
      final item = Map<String, dynamic>.from(raw);
      if (item['is_active'] != true) continue;
      final keyword = (item['keyword'] ?? '').toString().trim().toLowerCase();
      final content = (item['content'] ?? '').toString().trim();
      if (keyword.isNotEmpty && content.isNotEmpty && text.contains(keyword)) {
        return content;
      }
    }
    return null;
  }
}

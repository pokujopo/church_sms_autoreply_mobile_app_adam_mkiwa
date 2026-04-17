import 'app_boxes.dart';

class ContactService {
  static List<Map<String, dynamic>> all() {
    return AppBoxes.contactsBox.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> addOrUpdateContact({
    required String phone,
    String? name,
    String category = 'guest',
    bool isAllowed = true,
  }) async {
    final normalizedPhone = phone.trim();
    if (normalizedPhone.isEmpty) return;

    int? existingIndex;
    for (int i = 0; i < AppBoxes.contactsBox.length; i++) {
      final raw = AppBoxes.contactsBox.getAt(i);
      if (raw == null) continue;
      final item = Map<String, dynamic>.from(raw);
      if ((item['phone'] ?? '').toString() == normalizedPhone) {
        existingIndex = i;
        break;
      }
    }

    final payload = {
      'phone': normalizedPhone,
      'name': (name ?? '').trim(),
      'category': category,
      'is_allowed': isAllowed,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (existingIndex == null) {
      payload['created_at'] = DateTime.now().toIso8601String();
      await AppBoxes.contactsBox.add(payload);
    } else {
      final old = Map<String, dynamic>.from(AppBoxes.contactsBox.getAt(existingIndex));
      payload['created_at'] = old['created_at'] ?? DateTime.now().toIso8601String();
      await AppBoxes.contactsBox.putAt(existingIndex, payload);
    }
  }

  static Map<String, dynamic>? findByPhone(String phone) {
    for (final item in all()) {
      if ((item['phone'] ?? '').toString() == phone.trim()) {
        return item;
      }
    }
    return null;
  }

  static bool isAllowedSender(String phone) {
    final contact = findByPhone(phone);
    final bool allowGuests =
        AppBoxes.settingsBox.get('allow_guest_senders', defaultValue: true);

    if (contact == null) return allowGuests;

    final category = (contact['category'] ?? 'guest').toString();
    final isAllowed = contact['is_allowed'] ?? true;

    if (category == 'guest' && !allowGuests) return false;
    return isAllowed;
  }
}

import 'app_boxes.dart';
import 'encryption_service.dart';

class ContactService {
  static const _sensitive = ['phone', 'name'];

  static List<Map<String, dynamic>> all() {
    return AppBoxes.contactsBox.values
        .map((e) => EncryptionService.unprotectMap(Map<String, dynamic>.from(e), _sensitive))
        .toList();
  }

  static List<Map<String, dynamic>> sortedAll() {
    final items = all();
    items.sort((a, b) {
      final an = (a['name'] ?? '').toString().toLowerCase();
      final bn = (b['name'] ?? '').toString().toLowerCase();
      return an.compareTo(bn);
    });
    return items;
  }

  static Future<void> addOrUpdateContact({
    required String phone,
    String? name,
    String category = 'guest',
    bool isAllowed = true,
    bool isDeviceContact = false,
  }) async {
    final normalizedPhone = phone.trim();
    if (normalizedPhone.isEmpty) return;

    int? existingIndex;
    for (int i = 0; i < AppBoxes.contactsBox.length; i++) {
      final raw = AppBoxes.contactsBox.getAt(i);
      if (raw == null) continue;
      final item = EncryptionService.unprotectMap(Map<String, dynamic>.from(raw), _sensitive);
      if ((item['phone'] ?? '').toString() == normalizedPhone) {
        existingIndex = i;
        break;
      }
    }

    final payload = <String, dynamic>{
      'phone': normalizedPhone,
      'name': (name ?? '').trim(),
      'category': category,
      'is_allowed': isAllowed,
      'is_device_contact': isDeviceContact,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (existingIndex == null) {
      payload['created_at'] = DateTime.now().toIso8601String();
      await AppBoxes.contactsBox.add(EncryptionService.protectMap(payload, _sensitive));
    } else {
      final old = EncryptionService.unprotectMap(Map<String, dynamic>.from(AppBoxes.contactsBox.getAt(existingIndex)), _sensitive);
      payload['created_at'] = old['created_at'] ?? DateTime.now().toIso8601String();
      await AppBoxes.contactsBox.putAt(existingIndex, EncryptionService.protectMap(payload, _sensitive));
    }
  }

  static Future<void> removeByPhone(String phone) async {
    final target = phone.trim();
    for (int i = 0; i < AppBoxes.contactsBox.length; i++) {
      final raw = AppBoxes.contactsBox.getAt(i);
      if (raw == null) continue;
      final item = EncryptionService.unprotectMap(Map<String, dynamic>.from(raw), _sensitive);
      if ((item['phone'] ?? '').toString() == target) {
        await AppBoxes.contactsBox.deleteAt(i);
        return;
      }
    }
  }

  static Map<String, dynamic>? findByPhone(String phone) {
    final target = phone.trim();
    for (final item in all()) {
      if ((item['phone'] ?? '').toString() == target) {
        return item;
      }
    }
    return null;
  }

  static bool isAllowedSender(String phone) {
    final contact = findByPhone(phone);
    final bool allowGuests = AppBoxes.settingsBox.get('allow_guest_senders', defaultValue: true);
    if (contact == null) return allowGuests;
    final category = (contact['category'] ?? 'guest').toString();
    final isAllowed = contact['is_allowed'] ?? true;
    if (category == 'guest' && !allowGuests) return false;
    return isAllowed;
  }
}

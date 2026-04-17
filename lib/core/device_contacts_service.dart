import 'package:flutter_contacts/flutter_contacts.dart';

class DeviceContactsService {
  static Future<bool> requestPermission() async {
    final status = await FlutterContacts.permissions.request(
      PermissionType.readWrite,
    );
    return status == PermissionStatus.granted;
  }

  static Future<List<Map<String, String>>> getAllPhoneContacts() async {
    final granted = await requestPermission();
    if (!granted) return [];

    final contacts = await FlutterContacts.getAll(
      properties: {ContactProperty.name, ContactProperty.phone},
    );

    final List<Map<String, String>> results = [];

    for (final contact in contacts) {
      final name = contact.displayName?.trim() ?? '';

      for (final phone in contact.phones) {
        final number = phone.number.trim();
        if (number.isEmpty) continue;

        results.add({'name': name.isEmpty ? 'No Name' : name, 'phone': number});
      }
    }

    final seen = <String>{};
    final unique = <Map<String, String>>[];

    for (final item in results) {
      final normalized = _normalizePhone(item['phone'] ?? '');
      if (normalized.isEmpty) continue;
      if (seen.contains(normalized)) continue;

      seen.add(normalized);
      unique.add({'name': item['name'] ?? '', 'phone': normalized});
    }

    unique.sort((a, b) {
      final an = (a['name'] ?? '').toLowerCase();
      final bn = (b['name'] ?? '').toLowerCase();
      return an.compareTo(bn);
    });

    return unique;
  }

  static String _normalizePhone(String value) {
    return value.replaceAll(RegExp(r'[^0-9+]'), '').trim();
  }
}

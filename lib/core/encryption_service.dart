import 'dart:convert';

import 'app_boxes.dart';

class EncryptionService {
  static const _marker = '__enc_v1__';

  static bool get enabled =>
      AppBoxes.settingsBox.get('privacy_encryption_enabled', defaultValue: false) == true;

  static String get _pin =>
      (AppBoxes.settingsBox.get('app_pin', defaultValue: '') ?? '').toString();

  static String protect(String value) {
    if (!enabled || _pin.isEmpty || value.isEmpty) return value;
    final data = utf8.encode(value);
    final key = utf8.encode(_pin);
    final out = List<int>.generate(
      data.length,
      (i) => data[i] ^ key[i % key.length],
    );
    return '$_marker${base64Encode(out)}';
  }

  static String unprotect(String value) {
    if (!value.startsWith(_marker) || _pin.isEmpty) return value;
    try {
      final raw = base64Decode(value.substring(_marker.length));
      final key = utf8.encode(_pin);
      final out = List<int>.generate(
        raw.length,
        (i) => raw[i] ^ key[i % key.length],
      );
      return utf8.decode(out);
    } catch (_) {
      return value;
    }
  }

  static Map<String, dynamic> protectMap(
    Map<String, dynamic> item,
    List<String> sensitiveKeys,
  ) {
    final out = Map<String, dynamic>.from(item);
    for (final key in sensitiveKeys) {
      final value = out[key];
      if (value is String) out[key] = protect(value);
    }
    return out;
  }

  static Map<String, dynamic> unprotectMap(
    Map<String, dynamic> item,
    List<String> sensitiveKeys,
  ) {
    final out = Map<String, dynamic>.from(item);
    for (final key in sensitiveKeys) {
      final value = out[key];
      if (value is String) out[key] = unprotect(value);
    }
    return out;
  }
}

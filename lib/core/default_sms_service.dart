import 'package:flutter/services.dart';

class DefaultSmsService {
  static const MethodChannel _channel = MethodChannel('church_sms/default_sms');

  static Future<bool> isDefaultSmsApp() async {
    try {
      final result = await _channel.invokeMethod<bool>('isDefaultSmsApp');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestDefaultSmsApp() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestDefaultSmsApp');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}

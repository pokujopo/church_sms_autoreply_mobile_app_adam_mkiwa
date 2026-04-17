import 'package:flutter/services.dart';

class CallScreeningBridge {
  static const MethodChannel _channel =
      MethodChannel('church_sms_autoreply/call_screening');

  static Future<bool> requestRole() async {
    final result = await _channel.invokeMethod<bool>('requestCallScreeningRole');
    return result ?? false;
  }

  static Future<bool> isRoleHeld() async {
    final result = await _channel.invokeMethod<bool>('isCallScreeningRoleHeld');
    return result ?? false;
  }
}

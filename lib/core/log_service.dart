import 'app_boxes.dart';
import 'encryption_service.dart';

class LogService {
  static const _sensitive = ['phone', 'message', 'reply', 'source_phone', 'error'];

  static Future<void> add(Map<String, dynamic> log) async {
    final payload = Map<String, dynamic>.from(log);
    payload['time'] ??= DateTime.now().toIso8601String();
    await AppBoxes.logsBox.add(EncryptionService.protectMap(payload, _sensitive));
  }

  static List<Map<String, dynamic>> all() {
    return AppBoxes.logsBox.values
        .map((e) => EncryptionService.unprotectMap(Map<String, dynamic>.from(e), _sensitive))
        .toList();
  }

  static List<Map<String, dynamic>> allReversed() => all().reversed.toList();
}

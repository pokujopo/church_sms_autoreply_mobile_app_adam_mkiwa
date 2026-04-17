import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/app_boxes.dart';
import 'core/call_reject_sync_service.dart';
import 'core/schedule_engine_service.dart';
import 'core/sms_listener_service.dart';
import 'core/app_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await Hive.initFlutter();

  await AppBoxes.openAll();
  await CallRejectSyncService.syncAll();
  await ScheduleEngineService.processDueSchedules();
  await SmsListenerService.init();
  await AppNotificationService.init();

  runApp(const ChurchSmsApp());
}

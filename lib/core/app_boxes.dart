import 'package:hive_ce/hive.dart';

class AppBoxes {
  static const String keywords = 'keywords_box';
  static const String settings = 'settings_box';
  static const String logs = 'logs_box';
  static const String schedules = 'schedules_box';
  static const String blockedNumbers = 'blocked_numbers_box';
  static const String rejectHistory = 'reject_history_box';
  static const String forwardRules = 'forward_rules_box';
  static const String contacts = 'contacts_box';
  static const String groups = 'groups_box';
  static const String templates = 'templates_box';

  static Future<void> openAll() async {
    await Hive.openBox(keywords);
    await Hive.openBox(settings);
    await Hive.openBox(logs);
    await Hive.openBox(schedules);
    await Hive.openBox(blockedNumbers);
    await Hive.openBox(rejectHistory);
    await Hive.openBox(forwardRules);
    await Hive.openBox(contacts);
    await Hive.openBox(groups);
    await Hive.openBox(templates);
  }

  static Box get keywordsBox => Hive.box(keywords);
  static Box get settingsBox => Hive.box(settings);
  static Box get logsBox => Hive.box(logs);
  static Box get schedulesBox => Hive.box(schedules);
  static Box get blockedNumbersBox => Hive.box(blockedNumbers);
  static Box get rejectHistoryBox => Hive.box(rejectHistory);
  static Box get forwardRulesBox => Hive.box(forwardRules);
  static Box get contactsBox => Hive.box(contacts);
  static Box get groupsBox => Hive.box(groups);
  static Box get templatesBox => Hive.box(templates);
}

import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import '../core/app_localization.dart';
import '../core/log_service.dart';
import 'about_screen.dart';
import 'backup_sync_screen.dart';
import 'call_reject_screen.dart';
import 'contacts_screen.dart';
import 'dashboard_screen.dart';
import 'forwarding_screen.dart';
import 'keywords_screen.dart';
import 'manual_send_screen.dart';
import 'permission_screen.dart';
import 'schedule_sms_screen.dart';
import 'security_screen.dart';
import 'settings_screen.dart';
import 'sms_logs_screen.dart';
import 'templates_screen.dart';
import 'user_guide_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int keywordCount = 0;
  int logsCount = 0;
  int schedulesCount = 0;
  int templatesCount = 0;
  bool autoReplyEnabled = false;

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get cardColor => isDark ? const Color(0xFF16263A) : Colors.white;
  Color get subtitleColor => isDark ? Colors.white70 : Colors.black54;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  void loadData() {
    setState(() {
      keywordCount = AppBoxes.keywordsBox.length;
      logsCount = LogService.all().length;
      schedulesCount = AppBoxes.schedulesBox.length;
      templatesCount = AppBoxes.templatesBox.length;
      autoReplyEnabled = AppBoxes.settingsBox.get('auto_reply_enabled', defaultValue: false);
    });
  }

  Future<void> toggleAutoReply(bool value) async {
    await AppBoxes.settingsBox.put('auto_reply_enabled', value);
    loadData();
  }

  BoxDecoration _card() => BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(22), boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 4))]);

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': Icons.dashboard, 'title': AppLang.text('dashboard'), 'page': const DashboardScreen()},
      {'icon': Icons.key, 'title': AppLang.text('keywords'), 'page': const KeywordsScreen()},
      {'icon': Icons.calendar_today, 'title': AppLang.text('schedule_sms'), 'page': const ScheduleSmsScreen()},
      {'icon': Icons.list_alt, 'title': AppLang.text('sms_logs'), 'page': const SmsLogsScreen()},
      {'icon': Icons.forward_to_inbox, 'title': AppLang.text('forwarding'), 'page': const ForwardingScreen()},
      {'icon': Icons.send, 'title': AppLang.text('send_sms'), 'page': const ManualSendScreen()},
      {'icon': Icons.contacts, 'title': AppLang.text('contacts'), 'page': const ContactsScreen()},
      {'icon': Icons.call_end, 'title': AppLang.text('call_reject'), 'page': const CallRejectScreen()},
      {'icon': Icons.text_snippet, 'title': AppLang.text('templates'), 'page': const TemplatesScreen()},
      {'icon': Icons.cloud_upload, 'title': AppLang.text('backup_sync'), 'page': const BackupSyncScreen()},
      {'icon': Icons.lock, 'title': AppLang.text('security_privacy'), 'page': const SecurityScreen()},
      {'icon': Icons.menu_book, 'title': AppLang.text('user_guide'), 'page': const UserGuideScreen()},
      {'icon': Icons.security, 'title': AppLang.text('permissions'), 'page': const PermissionScreen()},
    ];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              _buildToggleCard(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _statCard(keywordCount.toString(), AppLang.text('keywords'), Icons.key)),
                  const SizedBox(width: 12),
                  Expanded(child: _statCard(schedulesCount.toString(), 'Scheduled', Icons.schedule)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _statCard(logsCount.toString(), 'Logs', Icons.list_alt)),
                  const SizedBox(width: 12),
                  Expanded(child: _statCard(templatesCount.toString(), AppLang.text('templates'), Icons.text_snippet)),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: GridView.builder(
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.1,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => item['page'] as Widget));
                        loadData();
                      },
                      child: Ink(
                        decoration: _card(),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(item['icon'] as IconData, size: 32, color: Colors.blueAccent),
                              const SizedBox(height: 14),
                              Text(item['title'] as String, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: const [
              Icon(Icons.sms, color: Colors.blue, size: 28),
              SizedBox(width: 10),
              Flexible(
                child: Text('Church SMS AutoReply', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            loadData();
          },
          icon: const Icon(Icons.settings),
        ),
        IconButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
          icon: const Icon(Icons.info_outline),
        ),
      ],
    );
  }

  Widget _buildToggleCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _card(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(AppLang.text('auto_reply'), style: const TextStyle(fontSize: 16)),
          Switch(value: autoReplyEnabled, onChanged: toggleAutoReply),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: _card(),
      child: Column(
        children: [
          Icon(icon, color: Colors.blueAccent),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: subtitleColor)),
        ],
      ),
    );
  }
}

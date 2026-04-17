import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import 'about_screen.dart';
import 'call_reject_screen.dart';
import 'contacts_screen.dart';
import 'forwarding_screen.dart';
import 'keywords_screen.dart';
import 'manual_send_screen.dart';
import 'permission_screen.dart';
import 'schedule_sms_screen.dart';
import 'settings_screen.dart';
import 'sms_logs_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int keywordCount = 0;
  int logsCount = 0;
  int schedulesCount = 0;
  bool autoReplyEnabled = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  void loadData() {
    setState(() {
      keywordCount = AppBoxes.keywordsBox.length;
      logsCount = AppBoxes.logsBox.length;
      schedulesCount = AppBoxes.schedulesBox.length;
      autoReplyEnabled =
          AppBoxes.settingsBox.get('auto_reply_enabled', defaultValue: false);
    });
  }

  Future<void> toggleAutoReply(bool value) async {
    await AppBoxes.settingsBox.put('auto_reply_enabled', value);
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      {
        'icon': Icons.key,
        'title': 'Keywords',
        'page': const KeywordsScreen(),
      },
      {
        'icon': Icons.calendar_today,
        'title': 'Schedule SMS',
        'page': const ScheduleSmsScreen(),
      },
      {
        'icon': Icons.list_alt,
        'title': 'SMS Logs',
        'page': const SmsLogsScreen(),
      },
      {
        'icon': Icons.forward_to_inbox,
        'title': 'Forwarding',
        'page': const ForwardingScreen(),
      },
      {
        'icon': Icons.send,
        'title': 'Send SMS',
        'page': const ManualSendScreen(),
      },
      {
        'icon': Icons.contacts,
        'title': 'Contacts',
        'page': const ContactsScreen(),
      },
      {
        'icon': Icons.call_end,
        'title': 'Call Reject',
        'page': const CallRejectScreen(),
      },
      {
        'icon': Icons.security,
        'title': 'Permissions',
        'page': const PermissionScreen(),
      },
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
              _buildStats(),
              const SizedBox(height: 20),
              _buildChart(),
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
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => item['page'] as Widget),
                        );
                        loadData();
                      },
                      child: Ink(
                        decoration: _card(),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(item['icon'] as IconData,
                                  size: 32, color: Colors.white70),
                              const SizedBox(height: 14),
                              Text(
                                item['title'] as String,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 16),
                              ),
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
        const Expanded(
          child: Row(
            children: [
              Icon(Icons.sms, color: Colors.blue, size: 28),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Church SMS AutoReply',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
            loadData();
          },
          icon: const Icon(Icons.settings),
        ),
        IconButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            );
          },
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
          const Text('AutoReply', style: TextStyle(fontSize: 16)),
          Switch(
            value: autoReplyEnabled,
            onChanged: toggleAutoReply,
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Row(
      children: [
        Expanded(child: _statCard(keywordCount.toString(), 'Keywords')),
        const SizedBox(width: 12),
        Expanded(child: _statCard(schedulesCount.toString(), 'Scheduled')),
      ],
    );
  }

  Widget _statCard(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22),
      decoration: _card(),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildChart() {
    final bars = List.generate(
      8,
      (i) => (logsCount * 5 + i * 8).clamp(10, 100).toDouble(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SMS USAGE',
            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Container(
          height: 140,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: _card(),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: bars
                .map(
                  (h) => Container(
                    width: 14,
                    height: h,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  BoxDecoration _card() {
    return BoxDecoration(
      color: const Color(0xFF16263A),
      borderRadius: BorderRadius.circular(22),
    );
  }
}

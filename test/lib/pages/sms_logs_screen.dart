import 'package:flutter/material.dart';

import '../core/app_boxes.dart';

class SmsLogsScreen extends StatefulWidget {
  const SmsLogsScreen({super.key});

  @override
  State<SmsLogsScreen> createState() => _SmsLogsScreenState();
}

class _SmsLogsScreenState extends State<SmsLogsScreen> {
  List<Map> logs = [];

  @override
  void initState() {
    super.initState();
    loadLogs();
  }

  void loadLogs() {
    final rawLogs = AppBoxes.logsBox.values.toList();
    setState(() {
      logs = rawLogs.map((item) => Map<String, dynamic>.from(item)).toList().reversed.toList();
    });
  }

  Future<void> deleteLog(int reversedIndex) async {
    final actualIndex = AppBoxes.logsBox.length - 1 - reversedIndex;
    await AppBoxes.logsBox.deleteAt(actualIndex);
    loadLogs();
  }

  Future<void> clearAllLogs() async {
    await AppBoxes.logsBox.clear();
    loadLogs();
  }

  void showClearDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16263A),
        title: const Text('Clear Logs'),
        content: const Text('Una uhakika unataka kufuta logs zote?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await clearAllLogs();
            },
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Color typeColor(String type) {
    switch (type) {
      case 'incoming_sms':
        return Colors.cyan;
      case 'auto_reply_sent':
      case 'scheduled_sms_sent':
      case 'manual_sms_sent':
        return Colors.green;
      case 'auto_reply_failed':
      case 'scheduled_sms_failed':
        return Colors.red;
      case 'auto_reply_blocked_cooldown':
        return Colors.orange;
      case 'forwarded_sms_sent':
        return Colors.purpleAccent;
      case 'forwarded_sms_failed':
        return Colors.deepOrange;
      case 'guest_blocked':
        return Colors.amber;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SMS Logs'),
        actions: [
          IconButton(onPressed: loadLogs, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: showClearDialog, icon: const Icon(Icons.delete_sweep)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: logs.isEmpty
            ? const Center(
                child: Text('No logs yet', style: TextStyle(fontSize: 18, color: Colors.white70)),
              )
            : ListView.builder(
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final item = logs[index];
                  final type = (item['type'] ?? '').toString();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16263A),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['phone'] ?? '',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('Message: ${item['message'] ?? ''}',
                            style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 4),
                        Text('Reply: ${item['reply'] ?? ''}',
                            style: const TextStyle(color: Colors.white70)),
                        if (item['source_phone'] != null)
                          Text('Source: ${item['source_phone']}',
                              style: const TextStyle(color: Colors.white70)),
                        if (item['error'] != null)
                          Text('Error: ${item['error']}',
                              style: const TextStyle(color: Colors.redAccent)),
                        const SizedBox(height: 4),
                        Text('Type: $type', style: TextStyle(color: typeColor(type))),
                        const SizedBox(height: 4),
                        Text('Time: ${item['time'] ?? ''}',
                            style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            onPressed: () => deleteLog(index),
                            icon: const Icon(Icons.delete, color: Colors.red),
                          ),
                        )
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

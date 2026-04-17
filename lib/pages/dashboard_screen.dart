import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import '../core/log_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int totalLogs = 0;
  int sentCount = 0;
  int incomingCount = 0;
  int rejectCount = 0;
  List<MapEntry<String, int>> topKeywords = [];
  List<double> weeklyBars = [];

  @override
  void initState() {
    super.initState();
    loadStats();
  }

  void loadStats() {
    final logs = LogService.all();
    totalLogs = logs.length;
    sentCount = logs.where((e) => ((e['type'] ?? '').toString()).contains('sent')).length;
    incomingCount = logs.where((e) => (e['type'] ?? '') == 'incoming_sms').length;
    rejectCount = AppBoxes.rejectHistoryBox.length;

    final map = <String, int>{};
    for (final raw in AppBoxes.keywordsBox.values) {
      final item = Map<String, dynamic>.from(raw);
      final keyword = (item['keyword'] ?? '').toString().trim();
      if (keyword.isNotEmpty) map[keyword] = (map[keyword] ?? 0) + 1;
    }
    topKeywords = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (topKeywords.length > 5) topKeywords = topKeywords.sublist(0, 5);

    final now = DateTime.now();
    weeklyBars = List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      final count = logs.where((e) {
        final t = DateTime.tryParse((e['time'] ?? '').toString());
        return t != null && t.year == day.year && t.month == day.month && t.day == day.day;
      }).length;
      return count.toDouble();
    });
    if (mounted) setState(() {});
  }

  BoxDecoration _card() => BoxDecoration(
        color: const Color(0xFF16263A),
        borderRadius: BorderRadius.circular(22),
      );

  Widget _stat(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _card(),
        child: Column(
          children: [
            Icon(icon, color: Colors.blueAccent),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxBar = weeklyBars.isEmpty ? 1.0 : weeklyBars.reduce((a, b) => a > b ? a : b).clamp(1, 9999);
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Dashboard'), actions: [IconButton(onPressed: loadStats, icon: const Icon(Icons.refresh))]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              _stat(totalLogs.toString(), 'Total Logs', Icons.list_alt),
              const SizedBox(width: 12),
              _stat(sentCount.toString(), 'SMS Sent', Icons.send),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat(incomingCount.toString(), 'Incoming', Icons.sms),
              const SizedBox(width: 12),
              _stat(rejectCount.toString(), 'Call Rejections', Icons.call_end),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SMS Usage (Last 7 Days)', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 18),
                SizedBox(
                  height: 160,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(weeklyBars.length, (index) {
                      final height = ((weeklyBars[index] / maxBar) * 110).clamp(10, 110).toDouble();
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(weeklyBars[index].toInt().toString(), style: const TextStyle(fontSize: 11, color: Colors.white60)),
                          const SizedBox(height: 6),
                          Container(width: 24, height: height, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(8))),
                          const SizedBox(height: 8),
                          Text(['M','T','W','T','F','S','S'][index]),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Top Keywords', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (topKeywords.isEmpty)
                  const Text('No keyword data yet', style: TextStyle(color: Colors.white70))
                else
                  ...topKeywords.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(child: Text(entry.key)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: Colors.blue.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                              child: Text(entry.value.toString()),
                            ),
                          ],
                        ),
                      )),
              ],
            ),
          )
        ],
      ),
    );
  }
}

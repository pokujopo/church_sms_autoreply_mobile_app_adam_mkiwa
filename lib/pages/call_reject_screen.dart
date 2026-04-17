import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_boxes.dart';
import '../core/call_reject_sync_service.dart';
import '../core/call_screening_service.dart';
import '../core/device_contacts_service.dart';

class CallRejectScreen extends StatefulWidget {
  const CallRejectScreen({super.key});

  @override
  State<CallRejectScreen> createState() => _CallRejectScreenState();
}

class _CallRejectScreenState extends State<CallRejectScreen> {
  final TextEditingController numberController = TextEditingController();
  final TextEditingController rejectReplyController = TextEditingController();

  bool callRejectEnabled = false;
  bool rejectAutoSmsEnabled = false;
  List<String> blockedNumbers = [];
  List<Map<String, dynamic>> rejectHistory = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> syncNativeCallRejectData() async {
    await CallRejectSyncService.syncAll();
  }

  Future<void> requestCallScreeningRole() async {
    await syncNativeCallRejectData();
    final granted = await CallScreeningBridge.requestRole();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(granted ? 'Call screening role granted' : 'Call screening role not granted')),
    );
    await loadData();
  }

  Future<void> loadNativeRejectHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('flutter.reject_history_json') ?? '[]';
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        rejectHistory = decoded.map((e) => Map<String, dynamic>.from(e)).toList().reversed.toList();
      } else {
        rejectHistory = [];
      }
    } catch (_) {
      rejectHistory = [];
    }
  }

  Future<void> clearRejectHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('flutter.reject_history_json', '[]');
    rejectHistory = [];
    if (mounted) setState(() {});
  }

  Future<void> loadData() async {
    final settingsBox = AppBoxes.settingsBox;
    callRejectEnabled = settingsBox.get('call_reject_enabled', defaultValue: false);
    rejectAutoSmsEnabled = settingsBox.get('reject_auto_sms_enabled', defaultValue: false);
    rejectReplyController.text = settingsBox.get(
      'reject_auto_sms_message',
      defaultValue: 'Sorry, we are unavailable right now. Please send SMS.',
    );
    blockedNumbers = AppBoxes.blockedNumbersBox.values.map((e) => e.toString()).toList();
    await loadNativeRejectHistory();
    if (mounted) setState(() {});
  }

  Future<void> saveBool(String key, bool value) async {
    await AppBoxes.settingsBox.put(key, value);
    await syncNativeCallRejectData();
    await loadData();
  }

  Future<void> saveRejectMessage() async {
    final text = rejectReplyController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reject SMS message haiwezi kuwa tupu')),
      );
      return;
    }
    await AppBoxes.settingsBox.put('reject_auto_sms_message', text);
    await syncNativeCallRejectData();
    await loadData();
  }

  Future<void> addBlockedNumber() async {
    final number = numberController.text.trim();
    if (number.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weka namba kwanza')),
      );
      return;
    }
    if (blockedNumbers.contains(number)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Namba tayari ipo kwenye blocked list')),
      );
      return;
    }
    await AppBoxes.blockedNumbersBox.add(number);
    await syncNativeCallRejectData();
    numberController.clear();
    await loadData();
  }


  Future<void> pickBlockedContact() async {
    final contacts = await DeviceContactsService.getAllPhoneContacts();
    if (!mounted) return;
    if (contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hakuna contacts za simu au permission haijaruhusiwa')),
      );
      return;
    }

    final selected = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF16263A),
      builder: (_) => _BlockedContactPickerSheet(contacts: contacts),
    );

    if (selected == null) return;
    numberController.text = selected['phone'] ?? '';
    await addBlockedNumber();
  }

  Future<void> removeBlockedNumber(int index) async {
    await AppBoxes.blockedNumbersBox.deleteAt(index);
    await syncNativeCallRejectData();
    await loadData();
  }

  Widget buildSwitchCard({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16263A),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          Switch(value: value, onChanged: (newValue) => onChanged(newValue)),
        ],
      ),
    );
  }

  InputDecoration inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFF1B3148),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );

  @override
  void dispose() {
    numberController.dispose();
    rejectReplyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Call Reject Mode'),
        actions: [
          IconButton(
            tooltip: 'Enable call screening',
            onPressed: requestCallScreeningRole,
            icon: const Icon(Icons.verified_user),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboardSpace),
          child: Column(
            children: [
              buildSwitchCard(
                title: 'Call Reject Mode',
                subtitle: 'Washa au zima blocked call handling',
                value: callRejectEnabled,
                onChanged: (value) => saveBool('call_reject_enabled', value),
              ),
              buildSwitchCard(
                title: 'Reject Auto SMS',
                subtitle: 'Tuma SMS baada ya reject call',
                value: rejectAutoSmsEnabled,
                onChanged: (value) => saveBool('reject_auto_sms_enabled', value),
              ),
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF16263A),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Blocked Numbers', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: numberController,
                            keyboardType: TextInputType.phone,
                            decoration: inputDecoration('Enter phone number'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: addBlockedNumber,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                          child: const Text('Add', style: TextStyle(color: Colors.white)),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          onPressed: pickBlockedContact,
                          icon: const Icon(Icons.contacts, color: Colors.blue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (blockedNumbers.isEmpty)
                      const Text('No blocked numbers yet', style: TextStyle(color: Colors.white70))
                    else
                      ...blockedNumbers.asMap().entries.map((entry) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1B3148),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ListTile(
                              title: Text(entry.value),
                              trailing: IconButton(
                                onPressed: () => removeBlockedNumber(entry.key),
                                icon: const Icon(Icons.delete, color: Colors.red),
                              ),
                            ),
                          )),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF16263A),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Reject Auto SMS Message', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: rejectReplyController,
                      maxLines: 3,
                      decoration: inputDecoration('Enter reject auto SMS'),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: saveRejectMessage,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                        child: const Text('Save Message', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF16263A),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Reject History', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        IconButton(onPressed: loadData, icon: const Icon(Icons.refresh, color: Colors.blue)),
                        IconButton(onPressed: clearRejectHistory, icon: const Icon(Icons.delete_sweep, color: Colors.red)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (rejectHistory.isEmpty)
                      const Text('No reject history yet', style: TextStyle(color: Colors.white70))
                    else
                      ...rejectHistory.map((item) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1B3148),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ListTile(
                              title: Text(item['phone'] ?? ''),
                              subtitle: Text(item['time'] ?? ''),
                              trailing: const Icon(Icons.call_end, color: Colors.red),
                            ),
                          )),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _BlockedContactPickerSheet extends StatefulWidget {
  final List<Map<String, String>> contacts;

  const _BlockedContactPickerSheet({required this.contacts});

  @override
  State<_BlockedContactPickerSheet> createState() => _BlockedContactPickerSheetState();
}

class _BlockedContactPickerSheetState extends State<_BlockedContactPickerSheet> {
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    searchController.addListener(() => setState(() {}));
  }

  List<Map<String, String>> get filtered {
    final q = searchController.text.trim().toLowerCase();
    if (q.isEmpty) return widget.contacts;
    return widget.contacts.where((item) {
      final name = (item['name'] ?? '').toLowerCase();
      final phone = (item['phone'] ?? '').toLowerCase();
      return name.contains(q) || phone.contains(q);
    }).toList();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          children: [
            const Text('Select Contact to Block', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search contact',
                filled: true,
                fillColor: const Color(0xFF1B3148),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  return ListTile(
                    title: Text((item['name'] ?? '').isNotEmpty ? item['name']! : 'No name'),
                    subtitle: Text(item['phone'] ?? ''),
                    onTap: () => Navigator.pop(context, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

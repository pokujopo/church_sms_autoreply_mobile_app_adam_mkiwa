import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  String smsStatus = 'Checking...';
  String notificationStatus = 'Checking...';
  String contactsStatus = 'Checking...';
  String phoneStatus = 'Checking...';

  @override
  void initState() {
    super.initState();
    loadStatuses();
  }

  Future<void> loadStatuses() async {
    final sms = await Permission.sms.status;
    final notification = await Permission.notification.status;
    final contacts = await Permission.contacts.status;
    final phone = await Permission.phone.status;

    setState(() {
      smsStatus = _formatStatus(sms);
      notificationStatus = _formatStatus(notification);
      contactsStatus = _formatStatus(contacts);
      phoneStatus = _formatStatus(phone);
    });
  }

  String _formatStatus(PermissionStatus status) {
    if (status.isGranted) return 'Granted';
    if (status.isDenied) return 'Denied';
    if (status.isPermanentlyDenied) return 'Permanently Denied';
    if (status.isRestricted) return 'Restricted';
    if (status.isLimited) return 'Limited';
    return 'Unknown';
  }

  Widget _card(String title, String status, VoidCallback onRequest) {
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
                Text(title,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text('Status: $status', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onRequest,
            child: const Text('Request', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  Future<void> _request(Permission p) async {
    await p.request();
    await loadStatuses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions'),
        actions: [
          IconButton(onPressed: loadStatuses, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _card('SMS Permission', smsStatus, () => _request(Permission.sms)),
          _card('Notification Permission', notificationStatus,
              () => _request(Permission.notification)),
          _card('Contacts Permission', contactsStatus,
              () => _request(Permission.contacts)),
          _card('Phone Permission', phoneStatus, () => _request(Permission.phone)),
        ],
      ),
    );
  }
}

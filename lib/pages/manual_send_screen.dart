import 'dart:async';

import 'package:flutter/material.dart';

import '../core/device_contacts_service.dart';
import '../core/manual_sms_service.dart';
import '../core/template_service.dart';

class ManualSendScreen extends StatefulWidget {
  const ManualSendScreen({super.key});

  @override
  State<ManualSendScreen> createState() => _ManualSendScreenState();
}

class _ManualSendScreenState extends State<ManualSendScreen> {
  final _messageController = TextEditingController();
  bool _sending = false;
  String? selectedPhone;
  String selectedName = '';
  String? selectedTemplateName;
  List<Map<String, dynamic>> threads = [];
  List<Map<String, dynamic>> messages = [];
  List<String> templateNames = [];
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    loadThreads();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _refreshQuietly(),
    );
  }

  void _refreshQuietly() {
    final newThreads = ManualSmsService.conversationThreads();
    final newMessages = selectedPhone != null
        ? ManualSmsService.conversation(selectedPhone!)
        : <Map<String, dynamic>>[];
    if (!_sameLength(threads, newThreads) ||
        !_sameLength(messages, newMessages)) {
      if (mounted) {
        setState(() {
          threads = newThreads;
          messages = newMessages;
          templateNames = TemplateService.names();
        });
      }
    }
  }

  bool _sameLength(List a, List b) => a.length == b.length;

  void loadThreads() {
    final data = ManualSmsService.conversationThreads();
    setState(() {
      threads = data;
      templateNames = TemplateService.names();
      if (selectedPhone != null) {
        messages = ManualSmsService.conversation(selectedPhone!);
      }
    });
  }

  Future<void> _pickStartChat() async {
    final contacts = await DeviceContactsService.getAllPhoneContacts();
    if (!mounted) return;
    final selected = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF16263A),
      builder: (_) => _SingleContactPickerSheet(contacts: contacts),
    );
    if (selected == null) return;
    setState(() {
      selectedPhone = selected['phone'] ?? '';
      selectedName = selected['name'] ?? '';
      messages = ManualSmsService.conversation(selectedPhone!);
    });
  }

  void _openThread(Map<String, dynamic> thread) {
    setState(() {
      selectedPhone = (thread['phone'] ?? '').toString();
      selectedName = (thread['display_name'] ?? '').toString();
      messages = ManualSmsService.conversation(selectedPhone!);
    });
  }

  Future<void> _send() async {
    final phone = selectedPhone?.trim() ?? '';
    final message = _messageController.text.trim();
    if (phone.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chagua chat na andika message')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await ManualSmsService.send(to: phone, message: message);
      _messageController.clear();
      loadThreads();
      if (!mounted) return;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send SMS: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  InputDecoration _input(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xFF1B3148),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: Colors.white38,
            ),
            const SizedBox(height: 16),
            const Text(
              'No chat yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bonyeza Start Chat kuchagua contact au namba ya kutuma SMS kama Google Messages.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _pickStartChat,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              icon: const Icon(Icons.add_comment, color: Colors.white),
              label: const Text(
                'Start Chat',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _threadList() {
    return ListView.builder(
      itemCount: threads.length,
      itemBuilder: (context, index) {
        final item = threads[index];
        final title =
            ((item['display_name'] ?? '').toString().trim()).isNotEmpty
            ? (item['display_name'] ?? '').toString()
            : (item['phone'] ?? '').toString();
        final subtitlePhone =
            ((item['display_name'] ?? '').toString().trim()).isNotEmpty
            ? (item['phone'] ?? '').toString()
            : '';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF16263A),
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            onTap: () => _openThread(item),
            leading: CircleAvatar(
              backgroundColor: Colors.blue.withOpacity(0.15),
              child: const Icon(Icons.person, color: Colors.blueAccent),
            ),
            title: Text(title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitlePhone.isNotEmpty)
                  Text(
                    subtitlePhone,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                Text(
                  (item['message'] ?? '').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        );
      },
    );
  }

  Widget _chatView() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF16263A),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => setState(() {
                  selectedPhone = null;
                  selectedName = '';
                  messages = [];
                }),
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedName.isNotEmpty
                          ? selectedName
                          : (selectedPhone ?? ''),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if (selectedName.isNotEmpty)
                      Text(
                        selectedPhone ?? '',
                        style: const TextStyle(color: Colors.white70),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            reverse: false,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final item = messages[index];
              final type = (item['type'] ?? '').toString();
              final isMine = type.contains('sent');
              final text = (item['message'] ?? '').toString().isNotEmpty
                  ? (item['message'] ?? '').toString()
                  : (item['reply'] ?? '').toString();
              final time = (item['time'] ?? '').toString();
              final prettyTime = time.contains('T') && time.length >= 16
                  ? time.replaceFirst('T', ' ').substring(0, 16)
                  : time;
              return Align(
                alignment: isMine
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.76,
                  ),
                  decoration: BoxDecoration(
                    color: isMine ? Colors.blue : const Color(0xFF16263A),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(text),
                      const SizedBox(height: 4),
                      Text(
                        prettyTime,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
          decoration: const BoxDecoration(color: Color(0xFF0B1E2D)),
          child: Column(
            children: [
              if (templateNames.isNotEmpty)
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        value: selectedTemplateName,
                        dropdownColor: const Color(0xFF16263A),
                        decoration: _input('Choose template'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('No template'),
                          ),
                          ...templateNames.map(
                            (name) => DropdownMenuItem<String?>(
                              value: name,
                              child: Text(name),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            selectedTemplateName = value;
                            if (value != null && value.isNotEmpty) {
                              _messageController.text =
                                  TemplateService.contentByName(value) ?? '';
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        if (selectedTemplateName != null &&
                            selectedTemplateName!.isNotEmpty) {
                          _messageController.text =
                              TemplateService.contentByName(
                                selectedTemplateName!,
                              ) ??
                              '';
                          setState(() {});
                        }
                      },
                      icon: const Icon(
                        Icons.text_snippet,
                        color: Colors.blueAccent,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      maxLines: 4,
                      minLines: 1,
                      decoration: _input('Type message'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.blue,
                    child: IconButton(
                      onPressed: _sending ? null : _send,
                      icon: Icon(
                        _sending ? Icons.hourglass_top : Icons.send,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showThreads = selectedPhone == null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send SMS'),
        actions: [
          IconButton(onPressed: loadThreads, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: showThreads
          ? FloatingActionButton.extended(
              onPressed: _pickStartChat,
              backgroundColor: Colors.blue,
              icon: const Icon(Icons.add_comment),
              label: const Text('Start Chat'),
            )
          : null,
      body: showThreads
          ? (threads.isEmpty ? _emptyState() : _threadList())
          : _chatView(),
    );
  }
}

class _SingleContactPickerSheet extends StatefulWidget {
  final List<Map<String, String>> contacts;
  const _SingleContactPickerSheet({required this.contacts});
  @override
  State<_SingleContactPickerSheet> createState() =>
      _SingleContactPickerSheetState();
}

class _SingleContactPickerSheetState extends State<_SingleContactPickerSheet> {
  final searchController = TextEditingController();
  final manualPhoneController = TextEditingController();
  List<Map<String, String>> get filtered {
    final q = searchController.text.trim().toLowerCase();
    if (q.isEmpty) return widget.contacts;
    return widget.contacts
        .where(
          (e) =>
              (e['name'] ?? '').toLowerCase().contains(q) ||
              (e['phone'] ?? '').toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    searchController.dispose();
    manualPhoneController.dispose();
    super.dispose();
  }

  InputDecoration _input(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xFF1B3148),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.86,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          children: [
            TextField(
              controller: searchController,
              decoration: _input('Search contact or number'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: manualPhoneController,
              keyboardType: TextInputType.phone,
              decoration: _input('Or type phone number directly'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final phone = manualPhoneController.text.trim();
                  if (phone.isEmpty) return;
                  Navigator.pop(context, {'name': '', 'phone': phone});
                },
                child: const Text('Use This Number'),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  return ListTile(
                    onTap: () => Navigator.pop(context, item),
                    title: Text(item['name'] ?? ''),
                    subtitle: Text(item['phone'] ?? ''),
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.withOpacity(0.15),
                      child: const Icon(Icons.person, color: Colors.blueAccent),
                    ),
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

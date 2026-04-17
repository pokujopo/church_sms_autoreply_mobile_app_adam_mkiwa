import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import '../core/schedule_engine_service.dart';

class ScheduleSmsScreen extends StatefulWidget {
  const ScheduleSmsScreen({super.key});

  @override
  State<ScheduleSmsScreen> createState() => _ScheduleSmsScreenState();
}

class _ScheduleSmsScreenState extends State<ScheduleSmsScreen> {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController messageController = TextEditingController();

  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  String repeatType = 'once';
  List<Map> schedules = [];

  @override
  void initState() {
    super.initState();
    loadSchedules();
    processSchedules();
  }

  Future<void> processSchedules() async {
    await ScheduleEngineService.processDueSchedules();
    loadSchedules();
  }

  void loadSchedules() {
    final rawData = AppBoxes.schedulesBox.values.toList();
    setState(() {
      schedules = rawData.map((item) => Map<String, dynamic>.from(item)).toList();
    });
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => selectedDate = picked);
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => selectedTime = picked);
  }

  Future<void> addSchedule() async {
    final phone = phoneController.text.trim();
    final message = messageController.text.trim();
    if (phone.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jaza namba na message')),
      );
      return;
    }
    if (selectedDate == null || selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chagua tarehe na muda')),
      );
      return;
    }

    await AppBoxes.schedulesBox.add({
      'phone': phone,
      'message': message,
      'date': selectedDate!.toIso8601String(),
      'time': '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}',
      'repeat_type': repeatType,
      'is_active': true,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
      'last_sent_at': null,
      'last_error': null,
    });

    phoneController.clear();
    messageController.clear();
    setState(() {
      selectedDate = null;
      selectedTime = null;
      repeatType = 'once';
    });
    loadSchedules();
  }

  Future<void> toggleSchedule(int index, bool value) async {
    final item = Map<String, dynamic>.from(AppBoxes.schedulesBox.getAt(index));
    item['is_active'] = value;
    await AppBoxes.schedulesBox.putAt(index, item);
    loadSchedules();
  }

  Future<void> deleteSchedule(int index) async {
    await AppBoxes.schedulesBox.deleteAt(index);
    loadSchedules();
  }

  String formatDate(String rawDate) {
    final date = DateTime.tryParse(rawDate);
    if (date == null) return rawDate;
    return '${date.day}/${date.month}/${date.year}';
  }

  Color statusColor(String status) {
    switch (status) {
      case 'sent':
        return Colors.green;
      case 'failed':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    messageController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFF1B3148),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );

  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16263A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: _inputDecoration('Phone number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: messageController,
            maxLines: 3,
            decoration: _inputDecoration('Message'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: pickDate,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3148)),
                  child: Text(
                    selectedDate == null ? 'Pick Date' : formatDate(selectedDate!.toIso8601String()),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: pickTime,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3148)),
                  child: Text(
                    selectedTime == null
                        ? 'Pick Time'
                        : '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: repeatType,
            dropdownColor: const Color(0xFF16263A),
            decoration: _inputDecoration('Repeat'),
            items: const [
              DropdownMenuItem(value: 'once', child: Text('Once')),
              DropdownMenuItem(value: 'daily', child: Text('Daily')),
              DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
              DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
            ],
            onChanged: (value) => setState(() => repeatType = value!),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: addSchedule,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: const Text('Add Schedule', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleList() {
    if (schedules.isEmpty) {
      return const Center(child: Text('No schedules yet', style: TextStyle(color: Colors.white70)));
    }

    return ListView.builder(
      itemCount: schedules.length,
      itemBuilder: (context, index) {
        final item = schedules[index];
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
              Text(item['phone'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(item['message'] ?? '', style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              Text('Date: ${formatDate(item['date'] ?? '')}', style: const TextStyle(color: Colors.white60)),
              Text('Time: ${item['time'] ?? ''}', style: const TextStyle(color: Colors.white60)),
              Text('Repeat: ${item['repeat_type'] ?? ''}', style: const TextStyle(color: Colors.blue)),
              Text(
                'Status: ${item['status'] ?? 'pending'}',
                style: TextStyle(color: statusColor((item['status'] ?? 'pending').toString())),
              ),
              if (item['last_error'] != null)
                Text('Error: ${item['last_error']}', style: const TextStyle(color: Colors.redAccent)),
              Row(
                children: [
                  Switch(
                    value: item['is_active'] ?? false,
                    onChanged: (value) => toggleSchedule(index, value),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => deleteSchedule(index),
                    icon: const Icon(Icons.delete, color: Colors.red),
                  )
                ],
              )
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Schedule SMS'),
        actions: [
          IconButton(
            onPressed: () async {
              await processSchedules();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Schedules processed')),
              );
            },
            icon: const Icon(Icons.play_arrow),
          ),
          IconButton(onPressed: loadSchedules, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboardSpace),
          child: Column(
            children: [
              _buildForm(),
              const SizedBox(height: 20),
              SizedBox(height: 320, child: _buildScheduleList()),
            ],
          ),
        ),
      ),
    );
  }
}

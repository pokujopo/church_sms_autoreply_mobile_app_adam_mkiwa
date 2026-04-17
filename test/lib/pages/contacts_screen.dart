import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import '../core/contact_service.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  String category = 'registered';
  List<Map<String, dynamic>> contacts = [];
  bool allowGuests = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  void loadData() {
    setState(() {
      contacts = ContactService.all();
      allowGuests = AppBoxes.settingsBox.get('allow_guest_senders', defaultValue: true);
    });
  }

  Future<void> addContact() async {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weka phone number')),
      );
      return;
    }

    await ContactService.addOrUpdateContact(
      phone: phone,
      name: name,
      category: category,
      isAllowed: true,
    );

    nameController.clear();
    phoneController.clear();
    setState(() => category = 'registered');
    loadData();
  }

  Future<void> toggleGuestAccess(bool value) async {
    await AppBoxes.settingsBox.put('allow_guest_senders', value);
    loadData();
  }

  Future<void> toggleContactAllowed(int index, bool value) async {
    final raw = AppBoxes.contactsBox.getAt(index);
    final item = Map<String, dynamic>.from(raw);
    item['is_allowed'] = value;
    item['updated_at'] = DateTime.now().toIso8601String();
    await AppBoxes.contactsBox.putAt(index, item);
    loadData();
  }

  Future<void> deleteContact(int index) async {
    await AppBoxes.contactsBox.deleteAt(index);
    loadData();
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
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Contacts Management')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboardSpace),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF16263A),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    TextField(controller: nameController, decoration: _input('Contact name')), 
                    const SizedBox(height: 12),
                    TextField(controller: phoneController, decoration: _input('Phone number')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: category,
                      dropdownColor: const Color(0xFF16263A),
                      decoration: _input('Category'),
                      items: const [
                        DropdownMenuItem(value: 'registered', child: Text('Registered')),
                        DropdownMenuItem(value: 'guest', child: Text('Guest')),
                      ],
                      onChanged: (value) => setState(() => category = value!),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: addContact,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                        child: const Text('Save Contact', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF16263A),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Allow Guests', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                          SizedBox(height: 6),
                          Text('Fungulia au fungia wageni', style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    Switch(value: allowGuests, onChanged: toggleGuestAccess),
                  ],
                ),
              ),
              if (contacts.isEmpty)
                const Text('No contacts yet', style: TextStyle(color: Colors.white70))
              else
                ...contacts.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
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
                        Text(item['name']?.toString().isNotEmpty == true ? item['name'] : 'No name',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(item['phone'] ?? '', style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 4),
                        Text('Category: ${item['category'] ?? 'guest'}', style: const TextStyle(color: Colors.blue)),
                        Row(
                          children: [
                            Switch(
                              value: item['is_allowed'] ?? true,
                              onChanged: (value) => toggleContactAllowed(index, value),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => deleteContact(index),
                              icon: const Icon(Icons.delete, color: Colors.red),
                            ),
                          ],
                        )
                      ],
                    ),
                  );
                })
            ],
          ),
        ),
      ),
    );
  }
}

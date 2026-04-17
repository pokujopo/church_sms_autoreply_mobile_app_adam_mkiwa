import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import '../core/contact_service.dart';
import '../core/device_contacts_service.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final searchController = TextEditingController();

  String category = 'registered';
  List<Map<String, dynamic>> contacts = [];
  List<Map<String, String>> phoneContacts = [];
  bool allowGuests = true;
  bool loadingPhoneContacts = true;

  @override
  void initState() {
    super.initState();
    loadData();
    loadPhoneContacts();
    searchController.addListener(() => setState(() {}));
  }

  void loadData() {
    setState(() {
      contacts = ContactService.sortedAll();
      allowGuests = AppBoxes.settingsBox.get('allow_guest_senders', defaultValue: true);
    });
  }

  Future<void> loadPhoneContacts() async {
    setState(() => loadingPhoneContacts = true);
    final results = await DeviceContactsService.getAllPhoneContacts();
    if (!mounted) return;
    setState(() {
      phoneContacts = results;
      loadingPhoneContacts = false;
    });
  }

  Future<void> addContact() async {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Weka phone number')));
      return;
    }
    await ContactService.addOrUpdateContact(phone: phone, name: name, category: category, isAllowed: true, isDeviceContact: false);
    nameController.clear();
    phoneController.clear();
    setState(() => category = 'registered');
    loadData();
  }

  Future<void> savePhoneContactAs({required Map<String, String> deviceContact, required String selectedCategory}) async {
    await ContactService.addOrUpdateContact(phone: deviceContact['phone'] ?? '', name: deviceContact['name'] ?? '', category: selectedCategory, isAllowed: true, isDeviceContact: true);
    loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${deviceContact['phone']} saved as $selectedCategory')));
  }

  Future<void> toggleGuestAccess(bool value) async {
    await AppBoxes.settingsBox.put('allow_guest_senders', value);
    loadData();
  }

  Future<void> toggleContactAllowedByPhone(String phone, bool value) async {
    final current = ContactService.findByPhone(phone);
    if (current == null) return;
    await ContactService.addOrUpdateContact(
      phone: phone,
      name: (current['name'] ?? '').toString(),
      category: (current['category'] ?? 'guest').toString(),
      isAllowed: value,
      isDeviceContact: current['is_device_contact'] == true,
    );
    loadData();
  }

  Future<void> deleteContactByPhone(String phone) async {
    await ContactService.removeByPhone(phone);
    loadData();
  }

  InputDecoration _input(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFF1B3148),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Map<String, dynamic>? _savedContactFor(String phone) {
    try {
      return contacts.firstWhere((item) => (item['phone'] ?? '') == phone);
    } catch (_) {
      return null;
    }
  }

  List<Map<String, String>> get filteredPhoneContacts {
    final query = searchController.text.trim().toLowerCase();
    if (query.isEmpty) return phoneContacts;
    return phoneContacts.where((item) {
      final name = (item['name'] ?? '').toLowerCase();
      final phone = (item['phone'] ?? '').toLowerCase();
      return name.contains(query) || phone.contains(query);
    }).toList();
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Contacts Management'), actions: [IconButton(onPressed: loadPhoneContacts, icon: const Icon(Icons.refresh))]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboardSpace),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF16263A), borderRadius: BorderRadius.circular(18)),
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
                      items: const [DropdownMenuItem(value: 'registered', child: Text('Registered')), DropdownMenuItem(value: 'guest', child: Text('Guest'))],
                      onChanged: (value) => setState(() => category = value!),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: addContact, child: const Text('Save Contact'))),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF16263A), borderRadius: BorderRadius.circular(18)),
                child: Row(children: [const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Allow Guests', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)), SizedBox(height: 6), Text('Fungulia au fungia wageni', style: TextStyle(color: Colors.white70))])), Switch(value: allowGuests, onChanged: toggleGuestAccess)]),
              ),
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF16263A), borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Phone Contacts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    const Text('Hapa user ataona contact zote zilizopo kwenye simu kisha achague registered au guest.', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 12),
                    TextField(controller: searchController, decoration: _input('Search contact')),
                    const SizedBox(height: 12),
                    if (loadingPhoneContacts)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator()))
                    else if (filteredPhoneContacts.isEmpty)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('No phone contacts found', style: TextStyle(color: Colors.white70)))
                    else
                      ...filteredPhoneContacts.map((item) {
                        final saved = _savedContactFor(item['phone'] ?? '');
                        final isSaved = saved != null;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(color: const Color(0xFF1B3148), borderRadius: BorderRadius.circular(14)),
                          child: ListTile(
                            title: Text((item['name'] ?? '').isNotEmpty ? item['name']! : 'No name'),
                            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item['phone'] ?? ''), if (isSaved) Text('Saved as ${saved['category']}', style: const TextStyle(color: Colors.blue))]),
                            trailing: Wrap(spacing: 8, children: [OutlinedButton(onPressed: () => savePhoneContactAs(deviceContact: item, selectedCategory: 'registered'), child: const Text('Register')), ElevatedButton(onPressed: () => savePhoneContactAs(deviceContact: item, selectedCategory: 'guest'), child: const Text('Guest'))]),
                          ),
                        );
                      }),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF16263A), borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Saved Contacts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  if (contacts.isEmpty)
                    const Text('No saved contacts yet', style: TextStyle(color: Colors.white70))
                  else
                    ...contacts.map((item) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(color: const Color(0xFF1B3148), borderRadius: BorderRadius.circular(14)),
                          child: ListTile(
                            title: Text(((item['name'] ?? '').toString().trim()).isNotEmpty ? (item['name'] ?? '').toString() : (item['phone'] ?? '').toString()),
                            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (((item['name'] ?? '').toString().trim()).isNotEmpty) Text((item['phone'] ?? '').toString()), Text('Category: ${(item['category'] ?? '').toString()}')]),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [Switch(value: item['is_allowed'] != false, onChanged: (v) => toggleContactAllowedByPhone((item['phone'] ?? '').toString(), v)), IconButton(onPressed: () => deleteContactByPhone((item['phone'] ?? '').toString()), icon: const Icon(Icons.delete, color: Colors.red))]),
                          ),
                        )),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

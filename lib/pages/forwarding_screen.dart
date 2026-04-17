import 'package:flutter/material.dart';

import '../core/app_localization.dart';
import '../core/device_contacts_service.dart';
import '../core/forwarding_service.dart';
import '../core/template_service.dart';

class ForwardingScreen extends StatefulWidget {
  const ForwardingScreen({super.key});

  @override
  State<ForwardingScreen> createState() => _ForwardingScreenState();
}

class _ForwardingScreenState extends State<ForwardingScreen> {
  final TextEditingController groupNameController = TextEditingController();
  final TextEditingController groupMessageController = TextEditingController();
  final TextEditingController ruleKeywordController = TextEditingController();

  List<Map<String, dynamic>> groups = [];
  List<Map<String, dynamic>> rules = [];
  List<String> templateNames = [];
  String? selectedGroupName;
  String? selectedTemplateName;
  String? selectedRuleGroupName;
  String? selectedRuleTemplateName;
  bool sending = false;

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get cardColor => isDark ? const Color(0xFF16263A) : Colors.white;
  Color get inputColor => isDark ? const Color(0xFF1B3148) : const Color(0xFFEAF0F8);

  @override
  void initState() {
    super.initState();
    loadGroups();
  }

  void loadGroups() {
    final all = ForwardingService.allGroups();
    all.sort((a, b) => (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
    final allRules = ForwardingService.allRules();
    setState(() {
      groups = all;
      rules = allRules;
      templateNames = TemplateService.names();
      if (groups.isEmpty) selectedGroupName = null;
      else if (!groups.any((e) => e['name'] == selectedGroupName)) selectedGroupName = groups.first['name']?.toString();
      if (!groups.any((e) => e['name'] == selectedRuleGroupName)) {
        selectedRuleGroupName = groups.isEmpty ? null : groups.first['name']?.toString();
      }
      if (selectedTemplateName != null && !templateNames.contains(selectedTemplateName)) selectedTemplateName = null;
      if (selectedRuleTemplateName != null && !templateNames.contains(selectedRuleTemplateName)) selectedRuleTemplateName = null;
    });
  }

  Future<void> createGroup() async {
    final name = groupNameController.text.trim();
    if (name.isEmpty) { _show('Andika jina la group kwanza'); return; }
    final contacts = await DeviceContactsService.getAllPhoneContacts();
    if (!mounted) return;
    if (contacts.isEmpty) { _show('Hakuna contacts za simu au permission haijaruhusiwa'); return; }
    final selectedNumbers = await showModalBottomSheet<List<String>>(context: context, isScrollControlled: true, backgroundColor: isDark ? const Color(0xFF16263A) : Colors.white, builder: (_) => _ContactMultiSelectSheet(contacts: contacts));
    if (selectedNumbers == null || selectedNumbers.isEmpty) return;
    await ForwardingService.createOrUpdateGroup(name: name, numbers: selectedNumbers);
    groupNameController.clear();
    loadGroups();
    if (!mounted) return;
    _show('Group $name created successfully');
  }

  Future<void> createRule() async {
    final keyword = ruleKeywordController.text.trim();
    final groupName = selectedRuleGroupName?.trim() ?? '';
    if (keyword.isEmpty || groupName.isEmpty) {
      _show('Andika keyword na uchague group');
      return;
    }
    await ForwardingService.saveKeywordGroupRule(
      keyword: keyword,
      groupName: groupName,
      templateName: selectedRuleTemplateName ?? '',
    );
    ruleKeywordController.clear();
    setState(() => selectedRuleTemplateName = null);
    loadGroups();
    _show('Forwarding auto rule saved');
  }

  Future<void> deleteGroup(String name) async { await ForwardingService.deleteGroupByName(name); loadGroups(); }

  Future<void> sendToSelectedGroup() async {
    final groupName = selectedGroupName;
    String message = groupMessageController.text.trim();
    if (selectedTemplateName != null && selectedTemplateName!.isNotEmpty) {
      message = TemplateService.contentByName(selectedTemplateName!) ?? message;
    }
    if (groupName == null || groupName.isEmpty) { _show('Chagua group kwanza'); return; }
    if (message.isEmpty) { _show('Andika message au chagua template kwanza'); return; }
    setState(() => sending = true);
    try {
      await ForwardingService.sendToGroup(groupName: groupName, message: message, templateName: selectedTemplateName ?? '');
      groupMessageController.clear();
      if (!mounted) return;
      _show('SMS sent to group $groupName');
    } catch (e) {
      if (!mounted) return;
      _show('Failed to send group SMS: $e');
    } finally { if (mounted) setState(() => sending = false); }
  }

  InputDecoration inputDecoration(String hint) => InputDecoration(hintText: hint, filled: true, fillColor: inputColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none));

  void _show(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  void dispose() { groupNameController.dispose(); groupMessageController.dispose(); ruleKeywordController.dispose(); super.dispose(); }

  Widget _rulesSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${AppLang.text('auto_reply')} ${AppLang.text('forwarding')}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('Tengeneza keyword rule ambayo SMS ikiingia itaforward message kwenda kwenye group ulilochagua.'),
        const SizedBox(height: 12),
        TextField(controller: ruleKeywordController, decoration: inputDecoration('Keyword mfano: youth')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: selectedRuleGroupName, decoration: inputDecoration('Select group'), items: groups.map((group) => DropdownMenuItem<String>(value: group['name']?.toString(), child: Text(group['name']?.toString() ?? ''))).toList(), onChanged: groups.isEmpty ? null : (value) => setState(() => selectedRuleGroupName = value)),
        const SizedBox(height: 12),
        if (templateNames.isNotEmpty) ...[
          DropdownButtonFormField<String?>(value: selectedRuleTemplateName, decoration: inputDecoration('Template (optional)'), items: [const DropdownMenuItem<String?>(value: null, child: Text('No template')), ...templateNames.map((name) => DropdownMenuItem<String?>(value: name, child: Text(name)))], onChanged: (value) => setState(() => selectedRuleTemplateName = value)),
          const SizedBox(height: 12),
        ],
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: createRule, child: const Text('Save Forward Rule'))),
      ]),
    );
  }

  Widget _rulesList() {
    if (rules.isEmpty) return const SizedBox.shrink();
    return Column(
      children: rules.asMap().entries.map((entry) {
        final index = entry.key;
        final rule = entry.value;
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Keyword: ${rule['keyword'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Group: ${rule['group_name'] ?? ''}'),
                  if (((rule['template_name'] ?? '').toString()).isNotEmpty) Text('Template: ${rule['template_name']}'),
                ]),
              ),
              Switch(value: rule['is_active'] == true, onChanged: (value) async { await ForwardingService.toggleRuleAt(index, value); loadGroups(); }),
              IconButton(onPressed: () async { await ForwardingService.deleteRuleAt(index); loadGroups(); }, icon: const Icon(Icons.delete, color: Colors.red)),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLang.text('forwarding'))),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Create Group', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)), const SizedBox(height: 8), const Text('Kama hakuna group, user acreate group, aandike jina lake, kisha achague contacts wa group hilo.'), const SizedBox(height: 12), TextField(controller: groupNameController, decoration: inputDecoration('Group name')), const SizedBox(height: 14), SizedBox(width: double.infinity, child: ElevatedButton(onPressed: createGroup, child: const Text('Create Group')))])),
        const SizedBox(height: 20),
        _rulesSection(),
        _rulesList(),
        const SizedBox(height: 20),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Send Group SMS', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)), const SizedBox(height: 12), DropdownButtonFormField<String>(value: selectedGroupName, decoration: inputDecoration('Select group'), items: groups.map((group) => DropdownMenuItem<String>(value: group['name']?.toString(), child: Text(group['name']?.toString() ?? ''))).toList(), onChanged: groups.isEmpty ? null : (value) => setState(() => selectedGroupName = value)), const SizedBox(height: 12), if (templateNames.isNotEmpty) ...[DropdownButtonFormField<String?>(value: selectedTemplateName, decoration: inputDecoration('Use template (optional)'), items: [const DropdownMenuItem<String?>(value: null, child: Text('No template')), ...templateNames.map((name) => DropdownMenuItem<String?>(value: name, child: Text(name)))], onChanged: (value) { setState(() { selectedTemplateName = value; if (value != null && value.isNotEmpty) groupMessageController.text = TemplateService.contentByName(value) ?? ''; }); }), const SizedBox(height: 12)], TextField(controller: groupMessageController, maxLines: 4, decoration: inputDecoration('Type one SMS to send to all group members')), const SizedBox(height: 14), SizedBox(width: double.infinity, child: ElevatedButton(onPressed: sending ? null : sendToSelectedGroup, child: Text(sending ? 'Sending...' : 'Send to Group')))])),
        const SizedBox(height: 20),
        if (groups.isEmpty) Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)), child: const Text('No group yet. Create group first.')) else ...groups.map((group) { final numbers = (group['numbers'] as List?)?.map((e) => e.toString()).toList() ?? []; return Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(group['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))), IconButton(onPressed: () => deleteGroup(group['name']?.toString() ?? ''), icon: const Icon(Icons.delete, color: Colors.red))]), const SizedBox(height: 8), Text('Members: ${numbers.length}'), const SizedBox(height: 8), ...numbers.map((n) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(n)))])); })]))
    );
  }
}

class _ContactMultiSelectSheet extends StatefulWidget {
  final List<Map<String, String>> contacts;
  const _ContactMultiSelectSheet({required this.contacts});
  @override
  State<_ContactMultiSelectSheet> createState() => _ContactMultiSelectSheetState();
}

class _ContactMultiSelectSheetState extends State<_ContactMultiSelectSheet> {
  final TextEditingController searchController = TextEditingController();
  final Set<String> selected = {};
  @override
  void initState() { super.initState(); searchController.addListener(() => setState(() {})); }
  List<Map<String, String>> get filtered { final q = searchController.text.trim().toLowerCase(); if (q.isEmpty) return widget.contacts; return widget.contacts.where((item) { final name = (item['name'] ?? '').toLowerCase(); final phone = (item['phone'] ?? '').toLowerCase(); return name.contains(q) || phone.contains(q); }).toList(); }
  @override
  void dispose() { searchController.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? const Color(0xFF1B3148) : const Color(0xFFEAF0F8);
    return SizedBox(height: MediaQuery.of(context).size.height * 0.85, child: Padding(padding: EdgeInsets.only(left: 16,right: 16,top: 16,bottom: MediaQuery.of(context).viewInsets.bottom + 16), child: Column(children: [TextField(controller: searchController, decoration: InputDecoration(hintText: 'Search contact', filled: true, fillColor: fill, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))), const SizedBox(height: 12), Expanded(child: ListView.builder(itemCount: filtered.length, itemBuilder: (context, index) { final item = filtered[index]; final phone = item['phone'] ?? ''; return CheckboxListTile(value: selected.contains(phone), onChanged: (value) { setState(() { if (value == true) selected.add(phone); else selected.remove(phone); }); }, title: Text(item['name'] ?? ''), subtitle: Text(phone)); })), const SizedBox(height: 10), SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(context, selected.toList()), child: const Text('Done'))) ])));
  }
}

import 'package:flutter/material.dart';

import '../core/template_service.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  final nameController = TextEditingController();
  final contentController = TextEditingController();
  final keywordController = TextEditingController();
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    setState(() => items = TemplateService.all());
  }

  Future<void> save() async {
    await TemplateService.save(
      name: nameController.text,
      content: contentController.text,
      keyword: keywordController.text,
    );
    nameController.clear();
    contentController.clear();
    keywordController.clear();
    load();
  }

  InputDecoration _input(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFF1B3148),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  @override
  void dispose() {
    nameController.dispose();
    contentController.dispose();
    keywordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Custom Templates')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF16263A), borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                TextField(controller: nameController, decoration: _input('Template name')),
                const SizedBox(height: 12),
                TextField(controller: keywordController, decoration: _input('Attach keyword (optional)')),
                const SizedBox(height: 12),
                TextField(controller: contentController, maxLines: 4, decoration: _input('Template message')),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: ElevatedButton(onPressed: save, child: const Text('Save'))),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...items.asMap().entries.map((entry) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF16263A), borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text((entry.value['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.bold))), IconButton(onPressed: () async { await TemplateService.deleteAt(entry.key); load(); }, icon: const Icon(Icons.delete, color: Colors.red))]),
                  if (((entry.value['keyword'] ?? '').toString()).isNotEmpty)
                    Text('Keyword: ${entry.value['keyword']}', style: const TextStyle(color: Colors.blueAccent)),
                  const SizedBox(height: 8),
                  Text((entry.value['content'] ?? '').toString(), style: const TextStyle(color: Colors.white70)),
                ]),
              )),
        ],
      ),
    );
  }
}

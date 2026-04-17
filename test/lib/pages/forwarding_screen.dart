import 'package:flutter/material.dart';

import '../core/app_boxes.dart';

class ForwardingScreen extends StatefulWidget {
  const ForwardingScreen({super.key});

  @override
  State<ForwardingScreen> createState() => _ForwardingScreenState();
}

class _ForwardingScreenState extends State<ForwardingScreen> {
  final TextEditingController keywordController = TextEditingController();
  final TextEditingController numbersController = TextEditingController();
  List<Map<String, dynamic>> rules = [];

  @override
  void initState() {
    super.initState();
    loadRules();
  }

  void loadRules() {
    final raw = AppBoxes.forwardRulesBox.values.toList();
    setState(() {
      rules = raw.map((e) => Map<String, dynamic>.from(e)).toList().reversed.toList();
    });
  }

  Future<void> addRule() async {
    final keyword = keywordController.text.trim();
    final numbersText = numbersController.text.trim();
    if (keyword.isEmpty || numbersText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jaza keyword na forwarding number(s)')),
      );
      return;
    }

    final numbers = numbersText.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (numbers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weka angalau namba moja')),
      );
      return;
    }

    await AppBoxes.forwardRulesBox.add({
      'keyword': keyword,
      'numbers': numbers,
      'is_active': true,
      'created_at': DateTime.now().toIso8601String(),
    });

    keywordController.clear();
    numbersController.clear();
    loadRules();
  }

  Future<void> deleteRule(int reversedIndex) async {
    final actualIndex = AppBoxes.forwardRulesBox.length - 1 - reversedIndex;
    await AppBoxes.forwardRulesBox.deleteAt(actualIndex);
    loadRules();
  }

  Future<void> toggleRule(int reversedIndex, bool value) async {
    final actualIndex = AppBoxes.forwardRulesBox.length - 1 - reversedIndex;
    final item = Map<String, dynamic>.from(AppBoxes.forwardRulesBox.getAt(actualIndex));
    item['is_active'] = value;
    await AppBoxes.forwardRulesBox.putAt(actualIndex, item);
    loadRules();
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
    keywordController.dispose();
    numbersController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Forwarding Rules')),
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
                    TextField(controller: keywordController, decoration: inputDecoration('Keyword to match')),
                    const SizedBox(height: 12),
                    TextField(
                      controller: numbersController,
                      maxLines: 2,
                      decoration: inputDecoration('Forward to numbers (comma separated)'),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: addRule,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                        child: const Text('Add Forwarding Rule', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (rules.isEmpty)
                const Text('No forwarding rules yet', style: TextStyle(color: Colors.white70))
              else
                ...rules.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final numbers = (item['numbers'] as List?)?.join(', ') ?? '';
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
                        Text(item['keyword'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                        const SizedBox(height: 8),
                        Text('Forward to: $numbers', style: const TextStyle(color: Colors.white70)),
                        Row(
                          children: [
                            Switch(
                              value: item['is_active'] ?? false,
                              onChanged: (value) => toggleRule(index, value),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => deleteRule(index),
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

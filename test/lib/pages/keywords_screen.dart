import 'package:flutter/material.dart';
import '../core/app_boxes.dart';

class KeywordsScreen extends StatefulWidget {
  const KeywordsScreen({super.key});

  @override
  State<KeywordsScreen> createState() => _KeywordsScreenState();
}

class _KeywordsScreenState extends State<KeywordsScreen> {
  final TextEditingController keywordController = TextEditingController();
  final TextEditingController replyController = TextEditingController();
  String selectedMatchType = 'contains';
  List<Map> keywords = [];

  @override
  void initState() {
    super.initState();
    loadKeywords();
  }

  void loadKeywords() {
    final rawData = AppBoxes.keywordsBox.values.toList();
    setState(() {
      keywords = rawData.map((item) => Map<String, dynamic>.from(item)).toList();
    });
  }

  Future<void> addKeyword() async {
    final keyword = keywordController.text.trim();
    final reply = replyController.text.trim();
    if (keyword.isEmpty || reply.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jaza keyword na reply message')),
      );
      return;
    }

    await AppBoxes.keywordsBox.add({
      'keyword': keyword,
      'reply': reply,
      'match_type': selectedMatchType,
      'is_active': true,
    });

    keywordController.clear();
    replyController.clear();
    setState(() => selectedMatchType = 'contains');
    loadKeywords();
  }

  Future<void> deleteKeyword(int index) async {
    await AppBoxes.keywordsBox.deleteAt(index);
    loadKeywords();
  }

  Future<void> toggleKeywordStatus(int index, bool value) async {
    final item = Map<String, dynamic>.from(AppBoxes.keywordsBox.getAt(index));
    item['is_active'] = value;
    await AppBoxes.keywordsBox.putAt(index, item);
    loadKeywords();
  }

  @override
  void dispose() {
    keywordController.dispose();
    replyController.dispose();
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
          TextField(controller: keywordController, decoration: _inputDecoration('Keyword')),
          const SizedBox(height: 12),
          TextField(
            controller: replyController,
            maxLines: 3,
            decoration: _inputDecoration('Reply message'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedMatchType,
            dropdownColor: const Color(0xFF16263A),
            decoration: _inputDecoration('Match Type'),
            items: const [
              DropdownMenuItem(value: 'contains', child: Text('Contains')),
              DropdownMenuItem(value: 'exact', child: Text('Exact')),
            ],
            onChanged: (value) => setState(() => selectedMatchType = value!),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: addKeyword,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: const Text('Add Keyword', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeywordList() {
    if (keywords.isEmpty) {
      return const Center(
        child: Text('No keywords yet', style: TextStyle(color: Colors.white70, fontSize: 18)),
      );
    }

    return ListView.builder(
      itemCount: keywords.length,
      itemBuilder: (context, index) {
        final item = keywords[index];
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
              Text(
                item['keyword'] ?? '',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(item['reply'] ?? '', style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item['match_type'] ?? 'contains',
                      style: const TextStyle(color: Colors.blue),
                    ),
                  ),
                  const Spacer(),
                  Switch(
                    value: item['is_active'] ?? false,
                    onChanged: (value) => toggleKeywordStatus(index, value),
                  ),
                  IconButton(
                    onPressed: () => deleteKeyword(index),
                    icon: const Icon(Icons.delete, color: Colors.red),
                  ),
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
      appBar: AppBar(title: const Text('Keywords')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboardSpace),
          child: Column(
            children: [
              _buildForm(),
              const SizedBox(height: 20),
              SizedBox(height: 320, child: _buildKeywordList()),
            ],
          ),
        ),
      ),
    );
  }
}

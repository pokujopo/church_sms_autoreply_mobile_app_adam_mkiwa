import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import 'about_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool autoReplyEnabled = false;
  bool fallbackReplyEnabled = true;
  bool notificationsEnabled = true;
  bool allowGuestSenders = true;

  final TextEditingController defaultReplyController = TextEditingController();
  final TextEditingController cooldownController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  void loadSettings() {
    final box = AppBoxes.settingsBox;
    setState(() {
      autoReplyEnabled = box.get('auto_reply_enabled', defaultValue: false);
      fallbackReplyEnabled = box.get('fallback_reply_enabled', defaultValue: true);
      notificationsEnabled = box.get('notifications_enabled', defaultValue: true);
      allowGuestSenders = box.get('allow_guest_senders', defaultValue: true);
      defaultReplyController.text = box.get(
        'default_reply_message',
        defaultValue: 'Thank you for contacting the church.',
      );
      cooldownController.text = box.get('cooldown_minutes', defaultValue: 5).toString();
    });
  }

  Future<void> saveBool(String key, bool value) async {
    await AppBoxes.settingsBox.put(key, value);
    loadSettings();
  }

  Future<void> saveCooldown() async {
    final minutes = int.tryParse(cooldownController.text.trim());
    if (minutes == null || minutes < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cooldown lazima iwe namba sahihi')),
      );
      return;
    }
    await AppBoxes.settingsBox.put('cooldown_minutes', minutes);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cooldown saved')),
    );
  }

  Future<void> saveDefaultReply() async {
    final text = defaultReplyController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Default reply message haiwezi kuwa tupu')),
      );
      return;
    }
    await AppBoxes.settingsBox.put('default_reply_message', text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Default reply saved')),
    );
  }

  Widget buildSwitchTile({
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
                Text(title,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(subtitle,
                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          Switch(value: value, onChanged: (newValue) => onChanged(newValue)),
        ],
      ),
    );
  }

  Widget buildTextCard({
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required String hint,
    required VoidCallback onSave,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16263A),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: const Color(0xFF1B3148),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    defaultReplyController.dispose();
    cooldownController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            tooltip: 'About App',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          buildSwitchTile(
            title: 'Auto Reply',
            subtitle: 'Washa au zima auto SMS reply',
            value: autoReplyEnabled,
            onChanged: (value) => saveBool('auto_reply_enabled', value),
          ),
          buildSwitchTile(
            title: 'Fallback Reply',
            subtitle: 'Tuma default reply kama hakuna keyword iliyomatch',
            value: fallbackReplyEnabled,
            onChanged: (value) => saveBool('fallback_reply_enabled', value),
          ),
          buildSwitchTile(
            title: 'Notifications',
            subtitle: 'Washa notifications za app',
            value: notificationsEnabled,
            onChanged: (value) => saveBool('notifications_enabled', value),
          ),
          buildSwitchTile(
            title: 'Allow Guests',
            subtitle: 'Wageni waruhusiwe kupokea automation',
            value: allowGuestSenders,
            onChanged: (value) => saveBool('allow_guest_senders', value),
          ),
          buildTextCard(
            title: 'Default Reply Message',
            subtitle: 'Message ya kutuma kama hakuna keyword iliyopatikana',
            controller: defaultReplyController,
            hint: 'Enter default reply message',
            onSave: saveDefaultReply,
            maxLines: 3,
          ),
          buildTextCard(
            title: 'Cooldown Minutes',
            subtitle: 'Zuia kutuma reply nyingi kwa muda mfupi',
            controller: cooldownController,
            hint: 'Enter cooldown in minutes',
            onSave: saveCooldown,
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }
}

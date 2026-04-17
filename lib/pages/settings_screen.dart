import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import '../core/app_localization.dart';
import 'about_screen.dart';
import 'backup_sync_screen.dart';
import 'security_screen.dart';
import 'templates_screen.dart';
import 'user_guide_screen.dart';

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
  String themeMode = 'dark';
  String language = 'en';

  final TextEditingController defaultReplyController = TextEditingController();
  final TextEditingController cooldownController = TextEditingController();

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get cardColor => isDark ? const Color(0xFF16263A) : Colors.white;
  Color get inputColor => isDark ? const Color(0xFF1B3148) : const Color(0xFFEAF0F8);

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
      themeMode = (box.get('theme_mode', defaultValue: 'dark') ?? 'dark').toString();
      language = (box.get('app_language', defaultValue: 'en') ?? 'en').toString();
      box.put('auto_backup_enabled', box.get('auto_backup_enabled', defaultValue: true));
      defaultReplyController.text = box.get('default_reply_message', defaultValue: 'Thank you for contacting the church.');
      cooldownController.text = box.get('cooldown_minutes', defaultValue: 5).toString();
    });
  }

  Future<void> saveBool(String key, bool value) async {
    await AppBoxes.settingsBox.put(key, value);
    loadSettings();
  }

  Future<void> saveThemeMode(String? value) async {
    if (value == null) return;
    await AppBoxes.settingsBox.put('theme_mode', value);
    if (!mounted) return;
    setState(() => themeMode = value);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLang.text('theme_saved'))));
  }

  Future<void> saveLanguage(String? value) async {
    if (value == null) return;
    await AppBoxes.settingsBox.put('app_language', value);
    if (!mounted) return;
    setState(() => language = value);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLang.text('language_saved'))));
  }

  Future<void> saveCooldown() async {
    final minutes = int.tryParse(cooldownController.text.trim());
    if (minutes == null || minutes < 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cooldown lazima iwe namba sahihi')));
      return;
    }
    await AppBoxes.settingsBox.put('cooldown_minutes', minutes);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cooldown saved')));
  }

  Future<void> saveDefaultReply() async {
    final text = defaultReplyController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Default reply message haiwezi kuwa tupu')));
      return;
    }
    await AppBoxes.settingsBox.put('default_reply_message', text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Default reply saved')));
  }

  Widget buildSwitchTile({required String title, required String subtitle, required bool value, required Function(bool) onChanged}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)), const SizedBox(height: 6), Text(subtitle, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 13))])), Switch(value: value, onChanged: (newValue) => onChanged(newValue))]),
    );
  }

  Widget buildTextCard({required String title, required String subtitle, required TextEditingController controller, required String hint, required VoidCallback onSave, int maxLines = 1, TextInputType keyboardType = TextInputType.text}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)), const SizedBox(height: 6), Text(subtitle, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 13)), const SizedBox(height: 12), TextField(controller: controller, maxLines: maxLines, keyboardType: keyboardType, decoration: InputDecoration(hintText: hint, filled: true, fillColor: inputColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))), const SizedBox(height: 12), SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onSave, child: Text(AppLang.text('save'))))]),
    );
  }

  Widget buildDropdownCard({required String title, required String subtitle, required String value, required List<DropdownMenuItem<String>> items, required ValueChanged<String?> onChanged}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)), const SizedBox(height: 6), Text(subtitle, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 13)), const SizedBox(height: 12), DropdownButtonFormField<String>(value: value, decoration: InputDecoration(filled: true, fillColor: inputColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)), items: items, onChanged: onChanged)]),
    );
  }

  Widget buildNavCard(String title, String subtitle, IconData icon, Widget page) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        leading: Icon(icon, color: Colors.blueAccent),
        title: Text(title),
        subtitle: Text(subtitle, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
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
        title: Text(AppLang.text('settings')),
        actions: [IconButton(tooltip: AppLang.text('about_app'), icon: const Icon(Icons.info_outline), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          buildSwitchTile(title: AppLang.text('auto_reply'), subtitle: 'Washa au zima auto SMS reply', value: autoReplyEnabled, onChanged: (value) => saveBool('auto_reply_enabled', value)),
          buildSwitchTile(title: 'Fallback Reply', subtitle: 'Tuma default reply kama hakuna keyword iliyomatch', value: fallbackReplyEnabled, onChanged: (value) => saveBool('fallback_reply_enabled', value)),
          buildSwitchTile(title: 'Notifications', subtitle: 'Washa notifications za app', value: notificationsEnabled, onChanged: (value) => saveBool('notifications_enabled', value)),
          buildSwitchTile(title: 'Allow Guests', subtitle: 'Wageni waruhusiwe kupokea automation', value: allowGuestSenders, onChanged: (value) => saveBool('allow_guest_senders', value)),
          buildDropdownCard(title: AppLang.text('theme_mode'), subtitle: 'Dark / Light / System', value: themeMode, items: [DropdownMenuItem(value: 'dark', child: Text(AppLang.text('dark'))), DropdownMenuItem(value: 'light', child: Text(AppLang.text('light'))), DropdownMenuItem(value: 'system', child: Text(AppLang.text('system')))], onChanged: saveThemeMode),
          buildDropdownCard(title: AppLang.text('language'), subtitle: 'App language', value: language, items: const [DropdownMenuItem(value: 'en', child: Text('English')), DropdownMenuItem(value: 'sw', child: Text('Kiswahili'))], onChanged: saveLanguage),
          buildTextCard(title: 'Default Reply Message', subtitle: 'Message ya kutuma kama hakuna keyword iliyopatikana', controller: defaultReplyController, hint: 'Enter default reply message', onSave: saveDefaultReply, maxLines: 3),
          buildTextCard(title: 'Cooldown Minutes', subtitle: 'Zuia kutuma reply nyingi kwa muda mfupi', controller: cooldownController, hint: 'Enter cooldown in minutes', onSave: saveCooldown, keyboardType: TextInputType.number),
          buildNavCard(AppLang.text('templates'), 'Unda template za SMS na keywords zake', Icons.text_snippet, const TemplatesScreen()),
          buildNavCard(AppLang.text('security_privacy'), 'PIN lock na encryption ya data', Icons.lock, const SecurityScreen()),
          buildNavCard(AppLang.text('backup_sync'), 'Google Drive backup na restore', Icons.cloud_upload, const BackupSyncScreen()),
          buildNavCard(AppLang.text('user_guide'), 'Maelekezo ya feature zote za app', Icons.menu_book, const UserGuideScreen()),
        ],
      ),
    );
  }
}

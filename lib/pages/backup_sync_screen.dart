import 'package:flutter/material.dart';

import '../core/app_boxes.dart';
import '../core/app_localization.dart';
import '../core/backup_sync_service.dart';
import '../core/google_drive_backup_service.dart';

class BackupSyncScreen extends StatefulWidget {
  const BackupSyncScreen({super.key});

  @override
  State<BackupSyncScreen> createState() => _BackupSyncScreenState();
}

class _BackupSyncScreenState extends State<BackupSyncScreen> {
  bool loading = false;
  bool signedIn = false;
  bool autoDriveBackup = false;
  String email = '';
  String lastAutoBackup = '';

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    await GoogleDriveBackupService.signInSilently();
    if (!mounted) return;
    setState(() {
      signedIn = GoogleDriveBackupService.currentUser != null;
      email = GoogleDriveBackupService.currentUser?.email ?? '';
      autoDriveBackup = AppBoxes.settingsBox.get('google_drive_auto_backup', defaultValue: false) == true;
      lastAutoBackup = (AppBoxes.settingsBox.get('google_drive_last_backup_at', defaultValue: '') ?? '').toString();
    });
  }

  Color get _cardColor => Theme.of(context).brightness == Brightness.dark ? const Color(0xFF16263A) : Colors.white;
  Color get _inputColor => Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1B3148) : const Color(0xFFEAF0F8);

  Future<void> _connectGoogle() async {
    setState(() => loading = true);
    try {
      final account = await GoogleDriveBackupService.signIn();
      if (account == null && mounted) {
        _show('Google account haijaunganishwa');
      }
    } catch (e) {
      if (mounted) _show('Google sign-in failed. Hakikisha SHA-1/Google config ni sahihi. Error: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
        _loadState();
      }
    }
  }

  Future<void> _backupNow() async {
    if (!signedIn) {
      _show(AppLang.text('not_connected_google'));
      return;
    }
    setState(() => loading = true);
    try {
      await BackupSyncService.backupToGoogleDrive();
      await AppBoxes.settingsBox.put('google_drive_auto_backup', true);
      if (mounted) _show(AppLang.text('backup_success'));
      await _loadState();
    } catch (e) {
      if (mounted) _show('Backup failed: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _restore() async {
    if (!signedIn) {
      _show(AppLang.text('not_connected_google'));
      return;
    }
    setState(() => loading = true);
    try {
      await BackupSyncService.restoreFromGoogleDrive();
      if (mounted) _show(AppLang.text('restore_success'));
    } catch (e) {
      if (mounted) _show('Restore failed: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _toggleAuto(bool value) async {
    if (value && !signedIn) {
      _show(AppLang.text('not_connected_google'));
      return;
    }
    await AppBoxes.settingsBox.put('google_drive_auto_backup', value);
    if (mounted) setState(() => autoDriveBackup = value);
  }

  void _show(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLang.text('google_drive_backup'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLang.text('automatic_backup'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                const SizedBox(height: 8),
                Text(
                  signedIn ? '${AppLang.text('signed_in_as')}: $email' : AppLang.text('not_connected_google'),
                ),
                const SizedBox(height: 8),
                Text(
                  lastAutoBackup.isEmpty ? 'No Google Drive backup yet' : 'Last backup: $lastAutoBackup',
                  style: const TextStyle(color: Colors.blueAccent),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: autoDriveBackup,
                  onChanged: _toggleAuto,
                  title: const Text('Enable automatic Google Drive backup'),
                  subtitle: const Text('App will silently sync backup after important changes'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading ? null : _connectGoogle,
                    child: Text(loading ? 'Please wait...' : AppLang.text('connect_google')),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading ? null : _backupNow,
                    child: Text(loading ? 'Please wait...' : AppLang.text('backup_now')),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading ? null : _restore,
                    child: Text(loading ? 'Please wait...' : AppLang.text('restore_backup')),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(18)),
            child: TextField(
              readOnly: true,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: 'Taarifa zako zita ifadhiwa kwa Google Drive.',
                filled: true,
                fillColor: _inputColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

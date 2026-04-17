import 'package:flutter/material.dart';

import '../core/app_localization.dart';

class UserGuideScreen extends StatelessWidget {
  const UserGuideScreen({super.key});

  Widget _section(BuildContext context, String title, String body, IconData icon) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF16263A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Colors.blue.withOpacity(0.15),
            child: Icon(icon, color: Colors.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(body),
            ]),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLang.text('user_guide'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(AppLang.text('guide_intro')),
          const SizedBox(height: 14),
          _section(context, 'Keywords & Auto Reply', 'Unda keyword na reply yake. Ukihitaji consistency zaidi, tumia template kwenye keyword badala ya kuandika reply kila mara.', Icons.key),
          _section(context, 'Send SMS', 'Bonyeza Start Chat, chagua contact au andika namba, kisha tuma SMS. Unaweza pia kuchagua template kwenye sehemu ya kuandika ujumbe.', Icons.send),
          _section(context, 'Schedule SMS', 'Chagua namba, message au template, tarehe, muda na repeat type. App itatuma SMS muda ukifika.', Icons.schedule),
          _section(context, 'Forwarding Groups', 'Tengeneza group, ongeza members, halafu unaweza kutuma SMS moja kwa group lote. Pia unaweza kuweka keyword rule ambayo itaforward SMS kwenda group fulani.', Icons.forward_to_inbox),
          _section(context, 'Contacts', 'App inaonyesha contacts za simu. Unaweza kusajili kama Registered au Guest kulingana na matumizi yako.', Icons.contacts),
          _section(context, 'Backup & Sync', 'Unganisha Google account kisha tumia Backup Now. Ukiwasha automatic backup, app itasave data yako hidden kwenye Google Drive.', Icons.cloud_upload),
          _section(context, 'Security', 'Washa PIN ili app ifunguke kwa usalama zaidi. Kwa fingerprint unaweza kuongeza local_auth kwenye pubspec kama ilivyoelekezwa kwenye README.', Icons.lock),
        ],
      ),
    );
  }
}

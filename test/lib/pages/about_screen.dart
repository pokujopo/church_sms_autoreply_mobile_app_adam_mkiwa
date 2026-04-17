import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About App')),
      body: const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Church SMS AutoReply',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Version 1.0.0', style: TextStyle(color: Colors.white70)),
            SizedBox(height: 20),
            Text(
              'Production-ready SMS automation app with auto reply, scheduler, forwarding, logs, contacts management, and call reject integration.',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 24),
            Text('Developer',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('Jboy Creator', style: TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

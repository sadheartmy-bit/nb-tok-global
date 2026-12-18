import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_panel_screen.dart';
import 'settings_screen.dart';

class NbTokHubMenuScreen extends StatelessWidget {
  const NbTokHubMenuScreen({super.key});

  static const String _ownerEmail = 'sadheartmy@gmail.com';

  bool get _isOwner {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    return email.trim().toLowerCase() == _ownerEmail;
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = _isOwner;

    return Scaffold(
      backgroundColor: const Color(0xFF0E0E12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E0E12),
        foregroundColor: Colors.white,
        title: const Text('Settings'),
        centerTitle: true,
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Admin Control Panel',
              icon: const Icon(
                Icons.admin_panel_settings_rounded,
                color: Color(0xFFFFBF24),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AdminPanelScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      body: const SettingsScreen(),
    );
  }
}

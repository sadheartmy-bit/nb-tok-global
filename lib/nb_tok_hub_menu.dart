import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_panel_screen.dart';
import 'live_social_hub.dart';
import 'settings_screen.dart';

class NbTokHubMenuScreen extends StatelessWidget {
  const NbTokHubMenuScreen({super.key});

  static const String _ownerEmail = 'sadheartmy@gmail.com';

  bool get _isOwner {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    return email.trim().toLowerCase() == _ownerEmail;
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = _isOwner;

    return Scaffold(
      backgroundColor: const Color(0xFF0E0E12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E0E12),
        foregroundColor: Colors.white,
        title: const Text('NB Tok Hub'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MenuCard(
            icon: Icons.live_tv_rounded,
            accentColor: const Color(0xFFFF2D55),
            title: 'Live Social Hub',
            subtitle: 'Live rooms, diamond taps, gifts & viewers',
                        onTap: () => _open(
              context,
              LiveSocialHubScreen(
                hostUserId:
                    Supabase.instance.client.auth.currentUser?.id ?? 'guest',
              ),
            ),

          ),
          const SizedBox(height: 12),
          _MenuCard(
            icon: Icons.settings_rounded,
            accentColor: const Color(0xFF38BDF8),
            title: 'Creator Settings',
            subtitle: 'Account controls, analytics & balance',
            onTap: () => _open(context, const SettingsScreen()),
          ),
          if (isOwner) ...[
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.admin_panel_settings_rounded,
              accentColor: const Color(0xFFFBBF24),
              title: 'Admin Control Panel',
              subtitle: 'Owner ledger & payout approvals',
              onTap: () => _open(context, const AdminPanelScreen()),
            ),
          ],
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF191922),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFFA1A1B5),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFA1A1B5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

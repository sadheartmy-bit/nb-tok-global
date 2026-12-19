import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'settings_wallet_bridge.dart';
import 'settings_wallet_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _bridge = NbSettingsWalletBridge();

  double _giftBalance = 0.0;
  double _contentBalance = 0.0;
  String _payoutSummary = 'Not configured';
  String _appLanguage = 'English';
  String _videoQuality = 'Auto (1080p HD)';

  bool _privateAccount = false;
  bool _allowComments = true;
  bool _allowDuetStitch = true;
  bool _allowDownloads = true;
  bool _pushNotifications = true;
  bool _dataSaver = false;
  bool _loadingWallet = true;

  @override
  void initState() {
    super.initState();
    _loadAllSettings();
  }

  Future<void> _loadAllSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final country = prefs.getString('payout_country') ?? '';
    final method = prefs.getString('payout_method') ?? '';
    final account = prefs.getString('payout_account') ?? '';

    NbCreatorWalletSnapshot snap = const NbCreatorWalletSnapshot(
      giftBalanceUsd: 0.0,
      contentMonetizationUsd: 0.0,
    );
    try {
      snap = await _bridge.loadWallet();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _giftBalance = snap.giftBalanceUsd;
      _contentBalance = snap.contentMonetizationUsd;
      _payoutSummary = account.isEmpty
          ? 'Auto-detect country & bank/card'
          : '$country • ${method.toUpperCase()}';
      _appLanguage = prefs.getString('app_language') ?? 'English';
      _videoQuality = prefs.getString('video_quality') ?? 'Auto (1080p HD)';
      _privateAccount = prefs.getBool('private_account') ?? false;
      _allowComments = prefs.getBool('allow_comments') ?? true;
      _allowDuetStitch = prefs.getBool('allow_duet_stitch') ?? true;
      _allowDownloads = prefs.getBool('allow_downloads') ?? true;
      _pushNotifications = prefs.getBool('push_notifications') ?? true;
      _dataSaver = prefs.getBool('data_saver') ?? false;
      _loadingWallet = false;
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _openGlobalWallet() async {
    await NbCreatorWalletSheet.show(context);
    await _loadAllSettings();
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickLanguage() async {
    const languages = [
      'English',
      'Nepali',
      'Hindi',
      'Arabic',
      'Spanish',
      'Japanese',
      'Korean',
    ];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF161616),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: languages
              .map(
                (lang) => ListTile(
                  title: Text(lang, style: const TextStyle(color: Colors.white)),
                  trailing: _appLanguage == lang
                      ? const Icon(Icons.check, color: Color(0xFFFF0050))
                      : null,
                  onTap: () => Navigator.of(ctx).pop(lang),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (chosen == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', chosen);
    if (mounted) setState(() => _appLanguage = chosen);
  }

  Future<void> _pickVideoQuality() async {
    const qualities = ['Auto (1080p HD)', '720p Standard', 'Data Saver 480p'];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF161616),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: qualities
              .map(
                (q) => ListTile(
                  title: Text(q, style: const TextStyle(color: Colors.white)),
                  trailing: _videoQuality == q
                      ? const Icon(Icons.check, color: Color(0xFFFF0050))
                      : null,
                  onTap: () => Navigator.of(ctx).pop(q),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (chosen == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('video_quality', chosen);
    if (mounted) setState(() => _videoQuality = chosen);
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      _showSnack('Signed out successfully.');
    } catch (e) {
      _showSnack('Sign out error: $e');
    }
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white60,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildMenuRow(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    Color iconColor = Colors.white,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF16161A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: ListTile(
        leading: Icon(icon, color: iconColor),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white54),
        onTap: onTap,
      ),
    );
  }

  Widget _buildSwitchRow(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF16161A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: SwitchListTile(
        secondary: Icon(icon, color: Colors.white),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        value: value,
        activeThumbColor: const Color(0xFFFF0050),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildWalletCard() {
    final totalUsd = _giftBalance + _contentBalance;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF23131B), Color(0xFF151722)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFF0050).withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Creator Balance (USD)',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                onPressed: _loadAllSettings,
                icon: const Icon(Icons.refresh, color: Colors.white70, size: 20),
              ),
            ],
          ),
          Text(
            _loadingWallet ? 'Loading...' : '\$${totalUsd.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Gifts (30%): \$${_giftBalance.toStringAsFixed(2)}  •  Content: \$${_contentBalance.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF0050),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: _openGlobalWallet,
              icon: const Icon(Icons.account_balance_wallet_rounded, size: 18),
              label: const Text('Withdraw / Payout Methods (Min \$10.00)'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final userEmail = user?.email ?? 'Not signed in';
    final userId = user?.id ?? '';

    return Container(
      color: const Color(0xFF0E0E12),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
        children: [
          _buildWalletCard(),
          _sectionHeader('CREATOR TOOLS & WALLET'),
          _buildMenuRow(
            Icons.payments_rounded,
            'Global Payout Account',
            _payoutSummary,
            _openGlobalWallet,
            iconColor: Colors.greenAccent,
          ),
          _buildMenuRow(
            Icons.gavel_rounded,
            'LIVE Rules & Safety',
            '1,000 followers & 18+ safety policy',
            () => NbSettingsWalletBridge.openLiveRules(context),
            iconColor: Colors.amberAccent,
          ),
          _sectionHeader('ACCOUNT & SECURITY'),
          _buildMenuRow(
            Icons.person_outline_rounded,
            'Account Email',
            userEmail,
            () {
              if (userId.isNotEmpty) {
                Clipboard.setData(ClipboardData(text: userId));
                _showSnack('User ID copied to clipboard.');
              }
            },
          ),
          _buildSwitchRow(
            Icons.lock_outline_rounded,
            'Private Account',
            'Only approved followers can view your posts',
            _privateAccount,
            (val) {
              setState(() => _privateAccount = val);
              _saveBool('private_account', val);
            },
          ),
          _sectionHeader('PRIVACY & INTERACTIONS'),
          _buildSwitchRow(
            Icons.comment_outlined,
            'Allow Comments',
            'Let viewers comment on your videos',
            _allowComments,
            (val) {
              setState(() => _allowComments = val);
              _saveBool('allow_comments', val);
            },
          ),
          _buildSwitchRow(
            Icons.auto_awesome_motion_rounded,
            'Allow Duet & Stitch',
            'Let creators duet or stitch with your videos',
            _allowDuetStitch,
            (val) {
              setState(() => _allowDuetStitch = val);
              _saveBool('allow_duet_stitch', val);
            },
          ),
          _buildSwitchRow(
            Icons.download_outlined,
            'Allow Video Downloads',
            'Let viewers save your public videos',
            _allowDownloads,
            (val) {
              setState(() => _allowDownloads = val);
              _saveBool('allow_downloads', val);
            },
          ),
          _sectionHeader('CONTENT & DISPLAY'),
          _buildMenuRow(
            Icons.language_rounded,
            'App Language',
            _appLanguage,
            _pickLanguage,
          ),
          _buildMenuRow(
            Icons.hd_outlined,
            'Video Playback Quality',
            _videoQuality,
            _pickVideoQuality,
          ),
          _buildSwitchRow(
            Icons.notifications_none_rounded,
            'Push Notifications',
            'Alerts for gifts, LIVE invites, and followers',
            _pushNotifications,
            (val) {
              setState(() => _pushNotifications = val);
              _saveBool('push_notifications', val);
            },
          ),
          _buildSwitchRow(
            Icons.data_saver_on_rounded,
            'Data Saver',
            'Reduce mobile data usage while streaming',
            _dataSaver,
            (val) {
              setState(() => _dataSaver = val);
              _saveBool('data_saver', val);
            },
          ),
          _sectionHeader('SUPPORT & LEGAL'),
          _buildMenuRow(
            Icons.shield_outlined,
            'Community Guidelines & Terms',
            'Safety standards and creator monetization terms',
            () => _showSnack(
              'NB Tok Global follows strict 18+ safety & copyright rules.',
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log Out'),
          ),
        ],
      ),
    );
  }
}

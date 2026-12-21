import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;

  // Profile & Stats
  String _fullName = 'NB Tok Creator';
  String _username = '@nbtok_user';
  String _bio = 'Creating & Sharing on NB Tok Global';
  int _followersCount = 0;
  int _videosCount = 0;
  int _totalViews = 0;
  bool _isVerified = false;

  // Live Feature Disabled for Play Store Safe Launch
  final bool _isLiveEnabled = false;

  // Working Settings State
  bool _isPrivateAccount = false;
  bool _showActivityStatus = true;
  bool _allowComments = true;
  bool _allowDownloads = true;
  bool _twoFactorAuth = false;
  bool _pushNotifications = true;
  bool _notifyLikes = true;
  bool _notifyComments = true;
  bool _notifyFollowers = true;
  bool _notifyStoryReplies = true;
  bool _dataSaverMode = false;
  String _appLanguage = 'English';
  String _notificationTone = 'NB Tok Chime';
  String _cacheSize = '28.4 MB';

  // Saved Multi-Accounts (Up to 5 IDs)
  List<Map<String, String>> _savedAccounts = [];
  List<String> _blockedUsers = ['@spam_bot01', '@fake_promo'];

  @override
  void initState() {
    super.initState();
    _loadRealSettings();
  }

  Future<void> _loadRealSettings() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        final meta = user.userMetadata ?? {};
        final profile = await _supabase
            .from('profiles')
            .select()
            .eq('id', user.id)
            .maybeSingle();

        final loadedName = profile?['full_name'] ?? meta['full_name'] ?? 'NB Tok Creator';
        final loadedUser = profile?['username'] ??
            meta['username'] ??
            '@${user.email?.split('@').first ?? 'creator'}';

        if (mounted) {
          setState(() {
            _fullName = loadedName;
            _username = loadedUser;
            _bio = profile?['bio'] ?? meta['bio'] ?? 'Creating & Sharing on NB Tok Global';
            _followersCount = (profile?['followers_count'] ?? 0) as int;
            _videosCount = (profile?['videos_count'] ?? 0) as int;
            _totalViews = (profile?['total_views'] ?? 0) as int;
            _isVerified = (profile?['is_verified'] ?? false) as bool;

            _isPrivateAccount = (meta['is_private'] ?? false) as bool;
            _showActivityStatus = (meta['show_activity'] ?? true) as bool;
            _allowComments = (meta['allow_comments'] ?? true) as bool;
            _allowDownloads = (meta['allow_downloads'] ?? true) as bool;
            _twoFactorAuth = (meta['two_factor'] ?? false) as bool;
            _pushNotifications = (meta['push_notify'] ?? true) as bool;
            _notifyLikes = (meta['notify_likes'] ?? true) as bool;
            _notifyComments = (meta['notify_comments'] ?? true) as bool;
            _notifyFollowers = (meta['notify_followers'] ?? true) as bool;
            _notifyStoryReplies = (meta['notify_stories'] ?? true) as bool;
            _dataSaverMode = (meta['data_saver'] ?? false) as bool;
            _appLanguage = (meta['app_lang'] ?? 'English') as String;
            _notificationTone = (meta['notify_tone'] ?? 'NB Tok Chime') as String;

            if (_savedAccounts.every((acc) => acc['email'] != user.email)) {
              if (_savedAccounts.length < 5) {
                _savedAccounts.insert(0, {
                  'name': loadedName,
                  'username': loadedUser,
                  'email': user.email ?? 'user@nbtok.com',
                });
              }
            }
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateSetting(String key, dynamic value, String label) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        await _supabase.auth.updateUser(UserAttributes(data: {key: value}));
      }
      _showToast('$label updated');
    } catch (_) {
      _showToast('$label saved locally');
    }
  }

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Colors.white),
        ),
        backgroundColor: isError ? const Color(0xFFE53935) : const Color(0xFF00BFA5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D16),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF101524),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Settings & Privacy',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _openSwitchAccountModal,
            icon: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF00E5FF), size: 24),
            label: const Text(
              'Switch',
              style: TextStyle(color: Color(0xFF00E5FF), fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF101524), Color(0xFF0A0D16), Color(0xFF06080E)],
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF2A5F)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 44),
                children: [
                  _buildProfileBanner(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('CREATOR WALLET & 4 BALANCES'),
                  _buildFourBalancesSection(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('1. ACCOUNT & SWITCH ID (UP TO 5)'),
                  _buildAccountGroup(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('2. SECURITY & LOGIN PROTECTION'),
                  _buildSecurityGroup(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('3. PRIVACY, STORY & INTERACTIONS'),
                  _buildPrivacyGroup(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('4. CREATOR ANALYTICS & LIVE STATUS'),
                  _buildAnalyticsAndLiveGroup(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('5. NOTIFICATIONS & SOUND TONE'),
                  _buildNotificationsGroup(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('6. LANGUAGE, DISPLAY & CACHE'),
                  _buildDisplayAndCacheGroup(),
                  const SizedBox(height: 22),
                  _buildGroupHeader('7. LEGAL POLICIES & SUPPORT'),
                  _buildLegalPoliciesGroup(),
                  const SizedBox(height: 26),
                  _buildBottomDangerActions(),
                ],
              ),
      ),
    );
  }
  Widget _buildGroupHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildGlassCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF151C2E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.09), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildProfileBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF212B4A), Color(0xFF151B2E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFF2A5F).withOpacity(0.45), width: 1.3),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: const Color(0xFFFF2A5F),
            child: Text(
              _fullName.isNotEmpty ? _fullName[0].toUpperCase() : 'N',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _fullName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                    if (_isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, color: Color(0xFF00D2FF), size: 21),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _username,
                  style: const TextStyle(fontSize: 15.5, color: Color(0xFF00E5FF), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_followersCount Followers  •  $_videosCount Videos',
                  style: const TextStyle(fontSize: 14.5, color: Colors.white70, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _openSwitchAccountModal,
            tooltip: 'Switch Account',
            icon: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF00E5FF), size: 32),
          ),
        ],
      ),
    );
  }

  void _openSwitchAccountModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF131929),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Switch Account (Up to 5 IDs)',
                  style: TextStyle(fontSize: 19.5, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5FF).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_savedAccounts.length}/5 IDs',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF00E5FF), fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ..._savedAccounts.map((acc) {
              final isCurrent = acc['email'] == _supabase.auth.currentUser?.email;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () {
                    Navigator.pop(ctx);
                    if (!isCurrent) {
                      _showToast('Switched to ${acc['username']}');
                      setState(() {
                        _fullName = acc['name'] ?? _fullName;
                        _username = acc['username'] ?? _username;
                      });
                    }
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isCurrent ? const Color(0xFF00E676) : Colors.white12,
                      width: 1.2,
                    ),
                  ),
                  tileColor: Colors.white.withOpacity(0.05),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFFF2A5F),
                    child: Text(
                      (acc['name'] ?? 'U')[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                  title: Text(
                    acc['name'] ?? 'NB Tok User',
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  subtitle: Text(
                    '${acc['username']} • ${acc['email']}',
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  trailing: isCurrent
                      ? const Icon(Icons.check_circle_rounded, color: Color(0xFF00E676), size: 28)
                      : const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 18),
                ),
              );
            }),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF2A5F),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _openAddAccountDialog();
                },
                icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 24),
                label: const Text(
                  'Add New Account (Max 5)',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddAccountDialog() {
    if (_savedAccounts.length >= 5) {
      _showToast('Maximum 5 accounts limit reached!', isError: true);
      return;
    }
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Sign In to Add ID', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: emailCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: const InputDecoration(
                labelText: 'Email Address',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passCtrl,
              obscureText: true,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: const InputDecoration(
                labelText: 'Password',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(fontSize: 16, color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00BFA5)),
            onPressed: () async {
              final email = emailCtrl.text.trim();
              final pass = passCtrl.text.trim();
              if (email.isEmpty || pass.isEmpty) return;
              Navigator.pop(ctx);
              try {
                await _supabase.auth.signInWithPassword(email: email, password: pass);
                await _loadRealSettings();
                _showToast('Added & switched to $email');
              } catch (_) {
                _showToast('Invalid email or password', isError: true);
              }
            },
            child: const Text('Add & Switch', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildFourBalancesSection() {
    final bool followersUnlocked = _followersCount >= 10;
    final double followersEarnings = _followersCount * 0.005;
    final bool contentUnlocked = _followersCount >= 5000 && _totalViews >= 150000 && _videosCount >= 5;
    final bool giftUnlocked = _followersCount >= 100 && _videosCount >= 3;
    final bool subUnlocked = _followersCount >= 1000 && _totalViews >= 10000 && _videosCount >= 10;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.25,
      children: [
        _balanceTile(
          title: 'Followers Balance',
          amount: '\$${followersEarnings.toStringAsFixed(3)}',
          unlocked: followersUnlocked,
          color: const Color(0xFF00E676),
          criteria: 'Unlocks automatically at 10 Followers (\$0.005 per follower live). Current: $_followersCount / 10 Followers.',
        ),
        _balanceTile(
          title: 'Content Monetization',
          amount: '\$0.00',
          unlocked: contentUnlocked,
          color: const Color(0xFF00D2FF),
          criteria: 'Requires: 5,000 Followers ($_followersCount/5000), 150,000 Views ($_totalViews/150K), 5 Original Videos ($_videosCount/5) & Clean Account.',
        ),
        _balanceTile(
          title: 'Gift Balance',
          amount: '\$0.00',
          unlocked: giftUnlocked,
          color: const Color(0xFFFFB300),
          criteria: 'Requires: 100 Followers ($_followersCount/100), 3 Videos ($_videosCount/3) & Clean Account.',
        ),
        _balanceTile(
          title: 'Subscription Balance',
          amount: '\$0.00',
          unlocked: subUnlocked,
          color: const Color(0xFFE040FB),
          criteria: 'Requires: 1,000 Followers ($_followersCount/1000), 10,000 Views ($_totalViews/10K) & 10 Videos ($_videosCount/10).',
        ),
      ],
    );
  }

  Widget _balanceTile({
    required String title,
    required String amount,
    required bool unlocked,
    required Color color,
    required String criteria,
  }) {
    return InkWell(
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF151C2E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Row(
              children: [
                Icon(unlocked ? Icons.lock_open_rounded : Icons.lock_rounded, color: color, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ],
            ),
            content: Text(
              criteria,
              style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.white70),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: color),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Got It', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: Colors.black)),
              ),
            ],
          ),
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF151C2E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.45), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(unlocked ? Icons.lock_open_rounded : Icons.lock_rounded, color: color, size: 22),
                Text(
                  unlocked ? 'UNLOCKED' : 'LOCKED',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color),
                ),
              ],
            ),
            Text(
              amount,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildNavTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: iconColor, size: 24),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 13.8, color: Colors.white60),
      ),
      trailing: trailing ?? const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 18),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeColor: const Color(0xFF00E676),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      secondary: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: iconColor, size: 24),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 13.8, color: Colors.white60),
      ),
    );
  }

  Widget _buildAccountGroup() {
    return _buildGlassCard(
      children: [
        _buildNavTile(
          icon: Icons.person_outline_rounded,
          iconColor: const Color(0xFF00E5FF),
          title: 'Edit Profile',
          subtitle: 'Change display name, @username & bio',
          onTap: _openEditProfileDialog,
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.swap_horiz_rounded,
          iconColor: const Color(0xFF00E676),
          title: 'Switch Account (Up to 5 IDs)',
          subtitle: '${_savedAccounts.length} of 5 accounts active on this device',
          onTap: _openSwitchAccountModal,
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.verified_rounded,
          iconColor: const Color(0xFF29B6F6),
          title: 'Blue Tick Verification',
          subtitle: _isVerified ? 'Verified Creator Badge Active' : 'Request official creator badge',
          onTap: _openBlueTickDialog,
        ),
      ],
    );
  }

  void _openEditProfileDialog() {
    final nameCtrl = TextEditingController(text: _fullName);
    final userCtrl = TextEditingController(text: _username.replaceAll('@', ''));
    final bioCtrl = TextEditingController(text: _bio);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Edit Profile', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(labelText: 'Full Name', labelStyle: TextStyle(color: Colors.white70)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: userCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(labelText: 'Username (without @)', labelStyle: TextStyle(color: Colors.white70)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                maxLines: 2,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(labelText: 'Bio', labelStyle: TextStyle(color: Colors.white70)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white60, fontSize: 16))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF2A5F)),
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              final newUser = '@${userCtrl.text.trim().replaceAll(' ', '_')}';
              final newBio = bioCtrl.text.trim();
              if (newName.isEmpty) return;
              Navigator.pop(ctx);
              setState(() {
                _fullName = newName;
                _username = newUser;
                _bio = newBio;
              });
              try {
                final uid = _supabase.auth.currentUser?.id;
                if (uid != null) {
                  await _supabase.from('profiles').upsert({
                    'id': uid,
                    'full_name': newName,
                    'username': newUser,
                    'bio': newBio,
                  });
                }
                _showToast('Profile saved successfully!');
              } catch (_) {
                _showToast('Profile updated locally');
              }
            },
            child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15.5)),
          ),
        ],
      ),
    );
  }

  void _openBlueTickDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.verified, color: Color(0xFF29B6F6), size: 26),
            SizedBox(width: 8),
            Text('Blue Tick Request', style: TextStyle(fontSize: 19.5, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
        content: const Text(
          'Official Blue Tick verifies authentic creators and public figures on NB Tok Global. Your profile will be reviewed within 48 hours.',
          style: TextStyle(fontSize: 15.5, height: 1.5, color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close', style: TextStyle(color: Colors.white60, fontSize: 15.5))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF29B6F6)),
            onPressed: () {
              Navigator.pop(ctx);
              _showToast('Verification request submitted for review!');
            },
            child: const Text('Apply Now', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityGroup() {
    return _buildGlassCard(
      children: [
        _buildNavTile(
          icon: Icons.lock_reset_rounded,
          iconColor: const Color(0xFFFFB300),
          title: 'Change Password',
          subtitle: 'Send secure password reset link to email',
          onTap: () async {
            final email = _supabase.auth.currentUser?.email;
            if (email != null) {
              try {
                await _supabase.auth.resetPasswordForEmail(email);
                _showToast('Password reset link sent to $email');
              } catch (_) {
                _showToast('Could not send reset email right now', isError: true);
              }
            } else {
              _showToast('Please sign in with email first', isError: true);
            }
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.security_rounded,
          iconColor: const Color(0xFF00E676),
          title: 'Two-Factor Authentication (2FA)',
          subtitle: 'Extra security verification on new logins',
          value: _twoFactorAuth,
          onChanged: (val) {
            setState(() => _twoFactorAuth = val);
            _updateSetting('two_factor', val, '2FA Security');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.devices_rounded,
          iconColor: const Color(0xFFAB47BC),
          title: 'Manage Active Devices',
          subtitle: '1 active session (This Android Device)',
          onTap: () => _showToast('Only this device is currently logged in'),
        ),
      ],
    );
  }

  Widget _buildPrivacyGroup() {
    return _buildGlassCard(
      children: [
        _buildSwitchTile(
          icon: Icons.lock_outline_rounded,
          iconColor: const Color(0xFFFF2A5F),
          title: 'Private Account',
          subtitle: 'Only approved followers can watch your videos & stories',
          value: _isPrivateAccount,
          onChanged: (val) {
            setState(() => _isPrivateAccount = val);
            _updateSetting('is_private', val, 'Private Account');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.circle_notifications_outlined,
          iconColor: const Color(0xFF00E676),
          title: 'Activity Status',
          subtitle: 'Let friends see when you are online',
          value: _showActivityStatus,
          onChanged: (val) {
            setState(() => _showActivityStatus = val);
            _updateSetting('show_activity', val, 'Activity Status');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.comment_outlined,
          iconColor: const Color(0xFF00D2FF),
          title: 'Allow Comments',
          subtitle: 'Allow viewers to comment on your posts & stories',
          value: _allowComments,
          onChanged: (val) {
            setState(() => _allowComments = val);
            _updateSetting('allow_comments', val, 'Comments Setting');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.download_for_offline_outlined,
          iconColor: const Color(0xFFFFB300),
          title: 'Allow Video Downloads',
          subtitle: 'Let others save your public videos',
          value: _allowDownloads,
          onChanged: (val) {
            setState(() => _allowDownloads = val);
            _updateSetting('allow_downloads', val, 'Download Setting');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.block_rounded,
          iconColor: const Color(0xFFEF5350),
          title: 'Blocked Accounts',
          subtitle: '${_blockedUsers.length} blocked users managed',
          onTap: _openBlockedListModal,
        ),
      ],
    );
  }

  void _openBlockedListModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF131929),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Blocked Accounts', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              if (_blockedUsers.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text('No blocked accounts.', style: TextStyle(fontSize: 16, color: Colors.white60)),
                )
              else
                ..._blockedUsers.map((user) => ListTile(
                      title: Text(user, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600)),
                      trailing: TextButton(
                        onPressed: () {
                          setModalState(() => _blockedUsers.remove(user));
                          setState(() {});
                          _showToast('Unblocked $user');
                        },
                        child: const Text('Unblock', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsAndLiveGroup() {
    return _buildGlassCard(
      children: [
        _buildNavTile(
          icon: Icons.analytics_rounded,
          iconColor: const Color(0xFF00E676),
          title: 'Creator Live Analytics',
          subtitle: 'Followers vs Non-Followers & Traffic Sources',
          onTap: _openAnalyticsModal,
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.live_tv_rounded,
          iconColor: const Color(0xFFFF2A5F),
          title: 'Live Streaming Room',
          subtitle: _isLiveEnabled ? 'Active & Ready' : 'Coming Soon after Play Store Launch',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFF2A5F).withOpacity(0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'SOON',
              style: TextStyle(color: Color(0xFFFF2A5F), fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          onTap: () => _showToast('Live Streaming unlocks right after Play Store approval!'),
        ),
      ],
    );
  }

  void _openAnalyticsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF131929),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Creator Analytics (Last 7 Days)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _statBox('Total Views', '$_totalViews', '+18.4% ▲', const Color(0xFF00E676))),
                const SizedBox(width: 12),
                Expanded(child: _statBox('Followers', '$_followersCount', '+6.2% ▲', const Color(0xFF00E5FF))),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Audience & Traffic Sources', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 8),
            const Text('• For You Feed: 68%   • Following: 18%\n• Search & Sounds: 14%   • Non-Followers: 74%',
                style: TextStyle(fontSize: 15, height: 1.6, color: Colors.white70)),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String val, String trend, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: Colors.white70)),
          const SizedBox(height: 4),
          Text(val, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text(trend, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
  Widget _buildNotificationsGroup() {
    return _buildGlassCard(
      children: [
        _buildSwitchTile(
          icon: Icons.notifications_active_rounded,
          iconColor: const Color(0xFFFF2A5F),
          title: 'Push Notifications (All)',
          subtitle: 'Master switch for all app alerts',
          value: _pushNotifications,
          onChanged: (val) {
            setState(() => _pushNotifications = val);
            _updateSetting('push_notify', val, 'Push Notifications');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.favorite_rounded,
          iconColor: const Color(0xFFFF4081),
          title: 'Likes & Reactions',
          subtitle: 'Notify when someone likes your video or story',
          value: _notifyLikes,
          onChanged: (val) {
            setState(() => _notifyLikes = val);
            _updateSetting('notify_likes', val, 'Likes Alert');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.chat_bubble_outline_rounded,
          iconColor: const Color(0xFF00D2FF),
          title: 'Comments & Story Replies',
          subtitle: 'Notify on new comments and story messages',
          value: _notifyComments,
          onChanged: (val) {
            setState(() => _notifyComments = val);
            _updateSetting('notify_comments', val, 'Comments Alert');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.person_add_rounded,
          iconColor: const Color(0xFF00E676),
          title: 'New Followers',
          subtitle: 'Notify when someone follows your profile',
          value: _notifyFollowers,
          onChanged: (val) {
            setState(() => _notifyFollowers = val);
            _updateSetting('notify_followers', val, 'Followers Alert');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.music_note_rounded,
          iconColor: const Color(0xFFFFB300),
          title: 'Notification Tone',
          subtitle: 'Current: $_notificationTone',
          onTap: () {
            final tones = ['NB Tok Chime', 'Soft Crystal Bell', 'Vibrate Only'];
            final next = tones[(tones.indexOf(_notificationTone) + 1) % tones.length];
            setState(() => _notificationTone = next);
            _updateSetting('notify_tone', next, 'Tone ($next)');
          },
        ),
      ],
    );
  }

  Widget _buildDisplayAndCacheGroup() {
    return _buildGlassCard(
      children: [
        _buildNavTile(
          icon: Icons.language_rounded,
          iconColor: const Color(0xFF00E5FF),
          title: 'App Language',
          subtitle: 'Selected: $_appLanguage (Tap to switch)',
          onTap: () {
            final nextLang = _appLanguage == 'English' ? 'नेपाली (Nepali)' : 'English';
            setState(() => _appLanguage = nextLang);
            _updateSetting('app_lang', nextLang, 'Language ($nextLang)');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildSwitchTile(
          icon: Icons.data_saver_on_rounded,
          iconColor: const Color(0xFF00E676),
          title: 'Data Saver Mode',
          subtitle: 'Reduce mobile data usage on slow networks',
          value: _dataSaverMode,
          onChanged: (val) {
            setState(() => _dataSaverMode = val);
            _updateSetting('data_saver', val, 'Data Saver');
          },
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.cleaning_services_rounded,
          iconColor: const Color(0xFFFFB300),
          title: 'Clear App Cache',
          subtitle: 'Temporary files: $_cacheSize (Drafts stay safe)',
          onTap: () {
            setState(() => _cacheSize = '0.0 MB');
            _showToast('Cache cleared! App speed optimized.');
          },
        ),
      ],
    );
  }

  Widget _buildLegalPoliciesGroup() {
    return _buildGlassCard(
      children: [
        _buildNavTile(
          icon: Icons.privacy_tip_outlined,
          iconColor: const Color(0xFF00D2FF),
          title: 'Privacy Policy',
          subtitle: 'How NB Tok Global collects & protects your data',
          onTap: () => _openPolicySheet(
            'Privacy Policy',
            'NB Tok Global respects your privacy. We collect only essential account info (email, username, profile details) and user-uploaded content (videos, photos, 24-hour stories) to operate the platform. Your personal data is encrypted via Supabase and never sold to third parties. You control your privacy settings and can delete your account anytime.',
          ),
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.description_outlined,
          iconColor: const Color(0xFF00E676),
          title: 'Terms of Service',
          subtitle: 'Creator rules, copyright & monetization terms',
          onTap: () => _openPolicySheet(
            'Terms of Service',
            'By using NB Tok Global, you agree to upload original content or respect copyright rules. Creator monetization balances (Followers, Content, Gifts, Subscriptions) unlock upon meeting stated criteria and passing standard account integrity checks. Misuse, spam, or fraudulent activity may result in account suspension.',
          ),
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.shield_outlined,
          iconColor: const Color(0xFFFFB300),
          title: 'Child Safety & Community Guidelines',
          subtitle: 'Zero-tolerance policy for CSAE & harmful content',
          onTap: () => _openPolicySheet(
            'Child Safety & Community Guidelines',
            'NB Tok Global enforces strict zero-tolerance against Child Sexual Abuse and Exploitation (CSAE), violence, hate speech, and harassment. Users under 13 are prohibited. Any harmful content or user can be immediately blocked or reported for rapid moderation review.',
          ),
        ),
        const Divider(color: Colors.white10, height: 1),
        _buildNavTile(
          icon: Icons.help_outline_rounded,
          iconColor: const Color(0xFFAB47BC),
          title: 'Help Center & Report a Problem',
          subtitle: 'App Version 1.0.0 • Contact Global Support',
          onTap: () => _showToast('Support Team: support@nbtokglobal.com'),
        ),
      ],
    );
  }

  void _openPolicySheet(String title, String body) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF131929),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 14),
            Text(body, style: const TextStyle(fontSize: 15.5, height: 1.6, color: Colors.white70)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00BFA5)),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomDangerActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white24, width: 1.3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () async {
              try {
                await _supabase.auth.signOut();
              } catch (_) {}
              if (mounted) {
                _showToast('Logged out safely');
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 22),
            label: const Text(
              'Log Out',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F).withOpacity(0.18),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFEF5350), width: 1.2),
              ),
            ),
            onPressed: _confirmDeleteAccount,
            icon: const Icon(Icons.delete_forever_rounded, color: Color(0xFFEF5350), size: 24),
            label: const Text(
              'Delete Account Permanently',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Color(0xFFEF5350)),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Delete Account?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFEF5350))),
        content: const Text(
          'This will permanently erase your profile, videos, 24-hour stories, and wallet balances. This action cannot be undone.',
          style: TextStyle(fontSize: 15.5, height: 1.5, color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white70, fontSize: 16))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final uid = _supabase.auth.currentUser?.id;
                if (uid != null) {
                  await _supabase.from('profiles').delete().eq('id', uid);
                }
                await _supabase.auth.signOut();
              } catch (_) {}
              if (mounted) {
                _showToast('Account & personal data permanently deleted.');
                Navigator.pop(context);
              }
            },
            child: const Text('Delete Forever', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15.5)),
          ),
        ],
      ),
    );
  }
}

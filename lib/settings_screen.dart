import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'video_speed_engine.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _blockedUsers = [];
  bool _isLoadingBlocks = true;

  bool _isPrivateAccount = false;
  bool _allowComments = true;
  bool _allowDuet = true;
  bool _dataSaver = false;
  bool _pushNotifications = true;
  bool _customSound = true;

  String _displayName = 'NB Tok User';
  String _username = '@nbtok_official';
  String _bio = 'Creating global videos on NB Tok 🌍✨';
  String _appLanguage = 'English';
  String _payoutMethod = 'Not Connected';
  String _payoutAccount = '';

  int _followersCount = 5;
  int _viewsCount = 120;
  double _followersBalance = 0.00;
  double _contentMonetizationBalance = 0.00;
  double _giftBalance = 0.45;
  double _subscriptionBalance = 0.00;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndBlocks();
  }

  Future<void> _loadSettingsAndBlocks() async {
    setState(() => _isLoadingBlocks = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final localBlocked = prefs.getStringList('blocked_users') ?? [];
      final currentUser = _supabase.auth.currentUser;

      setState(() {
        _isPrivateAccount = prefs.getBool('pref_private_account') ?? false;
        _allowComments = prefs.getBool('pref_allow_comments') ?? true;
        _allowDuet = prefs.getBool('pref_allow_duet') ?? true;
        _dataSaver = prefs.getBool('pref_data_saver') ?? false;
        _pushNotifications = prefs.getBool('pref_push_notif') ?? true;
        _customSound = prefs.getBool('pref_custom_sound') ?? true;
        _displayName = prefs.getString('profile_name') ?? 'NB Tok User';
        _username = prefs.getString('profile_username') ?? '@nbtok_official';
        _bio = prefs.getString('profile_bio') ?? 'Creating global videos on NB Tok 🌍✨';
        _appLanguage = prefs.getString('pref_language') ?? 'English';
        _payoutMethod = prefs.getString('payout_method') ?? 'Not Connected';
        _payoutAccount = prefs.getString('payout_account') ?? '';
        _followersCount = prefs.getInt('stat_followers') ?? 5;
        _viewsCount = prefs.getInt('stat_views') ?? 120;
        _followersBalance = prefs.getDouble('bal_followers') ?? 0.00;
        _contentMonetizationBalance = prefs.getDouble('bal_content') ?? 0.00;
        _giftBalance = prefs.getDouble('bal_gift') ?? 0.45;
        _subscriptionBalance = prefs.getDouble('bal_subscription') ?? 0.00;
      });

      List<Map<String, dynamic>> combinedList = [];
      if (currentUser != null) {
        try {
          final res = await _supabase
              .from('blocked_users')
              .select()
              .eq('blocker_id', currentUser.id);
          for (var row in res) {
            combinedList.add({
              'id': row['blocked_id']?.toString() ?? '',
              'username': row['blocked_username']?.toString() ?? 'User',
            });
          }
        } catch (_) {}
      }

      for (var item in localBlocked) {
        if (!combinedList.any((u) => u['id'] == item || u['username'] == item)) {
          combinedList.add({'id': item, 'username': item});
        }
      }

      if (mounted) {
        setState(() {
          _blockedUsers = combinedList;
          _isLoadingBlocks = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingBlocks = false);
    }
  }

  Future<void> _savePref(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  void _openEditProfileSheet() {
    final nameCtrl = TextEditingController(text: _displayName);
    final userCtrl = TextEditingController(text: _username.replaceFirst('@', ''));
    final bioCtrl = TextEditingController(text: _bio);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161616),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Edit Profile', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Full Name',
                labelStyle: TextStyle(color: Colors.white60),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: userCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Username',
                labelStyle: TextStyle(color: Colors.white60),
                prefixText: '@',
                prefixStyle: TextStyle(color: Colors.pinkAccent),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bioCtrl,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Bio',
                labelStyle: TextStyle(color: Colors.white60),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050), padding: const EdgeInsets.symmetric(vertical: 12)),
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  final cleanName = nameCtrl.text.trim().isEmpty ? 'NB Tok User' : nameCtrl.text.trim();
                  final cleanUser = '@${userCtrl.text.trim().isEmpty ? 'nbtok_official' : userCtrl.text.trim().replaceAll(' ', '_')}';
                  final cleanBio = bioCtrl.text.trim();
                  await prefs.setString('profile_name', cleanName);
                  await prefs.setString('profile_username', cleanUser);
                  await prefs.setString('profile_bio', cleanBio);
                  if (_supabase.auth.currentUser != null) {
                    try {
                      await _supabase.from('profiles').upsert({
                        'id': _supabase.auth.currentUser!.id,
                        'full_name': cleanName,
                        'username': cleanUser.replaceFirst('@', ''),
                        'bio': cleanBio,
                      });
                    } catch (_) {}
                  }
                  if (mounted) {
                    setState(() {
                      _displayName = cleanName;
                      _username = cleanUser;
                      _bio = cleanBio;
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated successfully ✅')));
                  }
                },
                child: const Text('Save Profile', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
  void _openAuthSheet() {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool isSignUp = false;
    bool busy = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161616),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(isSignUp ? 'Create NB Tok Account' : 'Sign In to NB Tok Global', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  labelStyle: TextStyle(color: Colors.white60),
                  prefixIcon: Icon(Icons.email_outlined, color: Colors.white54),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Password (min 6 characters)',
                  labelStyle: TextStyle(color: Colors.white60),
                  prefixIcon: Icon(Icons.lock_outline, color: Colors.white54),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050), padding: const EdgeInsets.symmetric(vertical: 12)),
                  onPressed: busy
                      ? null
                      : () async {
                          final email = emailCtrl.text.trim();
                          final pass = passCtrl.text.trim();
                          if (email.isEmpty || pass.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter valid email and 6+ char password')));
                            return;
                          }
                          setModalState(() => busy = true);
                          try {
                            if (isSignUp) {
                              await _supabase.auth.signUp(email: email, password: pass);
                            } else {
                              await _supabase.auth.signInWithPassword(email: email, password: pass);
                            }
                            if (mounted) {
                              Navigator.pop(ctx);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isSignUp ? 'Account created & signed in! 🎉' : 'Signed in successfully! ✅')));
                            }
                          } catch (e) {
                            setModalState(() => busy = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Auth error: $e')));
                            }
                          }
                        },
                  child: Text(busy ? 'Please wait...' : (isSignUp ? 'Sign Up' : 'Sign In'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white24)),
                      onPressed: () async {
                        try {
                          await _supabase.auth.signInWithOAuth(OAuthProvider.google);
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.g_mobiledata, color: Colors.redAccent, size: 24),
                      label: const Text('Google', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white24)),
                      onPressed: () async {
                        try {
                          await _supabase.auth.signInWithOAuth(OAuthProvider.facebook);
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.facebook, color: Colors.blueAccent, size: 20),
                      label: const Text('Facebook', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => setModalState(() => isSignUp = !isSignUp),
                child: Text(isSignUp ? 'Already have an account? Sign In' : 'New to NB Tok? Create Account', style: const TextStyle(color: Color(0xFF00F2EA))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPayoutSetupDialog(StateSetter setModalState) {
    String selectedMethod = _payoutMethod == 'Not Connected' ? 'eSewa / Khalti' : _payoutMethod;
    final accCtrl = TextEditingController(text: _payoutAccount);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text('Payout & Bank Setup 💳', style: TextStyle(color: Colors.white, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedMethod,
                dropdownColor: const Color(0xFF222222),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Select Payout Method',
                  labelStyle: TextStyle(color: Colors.white60),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                ),
                items: ['eSewa / Khalti', 'Bank Transfer (Global)', 'PayPal / Wise', 'UAE Exchange / Card']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlgState(() => selectedMethod = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: accCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Account Number / Wallet ID / Email',
                  labelStyle: TextStyle(color: Colors.white60),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
              onPressed: () async {
                final acc = accCtrl.text.trim();
                if (acc.isEmpty) return;
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('payout_method', selectedMethod);
                await prefs.setString('payout_account', acc);
                if (mounted) {
                  setState(() {
                    _payoutMethod = selectedMethod;
                    _payoutAccount = acc;
                  });
                  setModalState(() {});
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payout method saved ✅')));
                }
              },
              child: const Text('Save Account', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
  Widget _balanceCard(String title, double amount, IconData icon, Color accent, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('\$${amount.toStringAsFixed(2)}', style: TextStyle(color: accent, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white38, fontSize: 10)),
        ],
      ),
    );
  }

  void _openMonetizationSheet() {
    final double followerPct = (_followersCount / 5000).clamp(0.0, 1.0);
    final double viewPct = (_viewsCount / 150000).clamp(0.0, 1.0);
    final double legacyPct = (_followersCount / 20000).clamp(0.0, 1.0);
    final double totalWithdrawable = _followersBalance + _contentMonetizationBalance + _giftBalance + _subscriptionBalance;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161616),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => SizedBox(
          height: MediaQuery.of(context).size.height * 0.88,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: Text('Creator Monetization & Wallet 💎', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.55,
                    children: [
                      _balanceCard('Followers Balance', _followersBalance, Icons.people_alt_rounded, const Color(0xFF00F2EA), 'Milestone & follower rewards'),
                      _balanceCard('Content Monetization', _contentMonetizationBalance, Icons.video_library_rounded, Colors.pinkAccent, '5K Followers + 150K Views'),
                      _balanceCard('Gift Balance', _giftBalance, Icons.diamond_rounded, Colors.amberAccent, 'Live & video diamond gifts'),
                      _balanceCard('Subscription Balance', _subscriptionBalance, Icons.star_rounded, Colors.greenAccent, 'Monthly supporter plans'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Content Monetization Eligibility', style: TextStyle(color: Color(0xFF00F2EA), fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 8),
                      Text('Followers: $_followersCount / 5,000', style: const TextStyle(color: Colors.white, fontSize: 13)),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: followerPct, color: const Color(0xFF00F2EA), backgroundColor: Colors.white12),
                      const SizedBox(height: 10),
                      Text('Total Video Views: $_viewsCount / 150,000', style: const TextStyle(color: Colors.white, fontSize: 13)),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: viewPct, color: const Color(0xFFFF0050), backgroundColor: Colors.white12),
                      const SizedBox(height: 8),
                      Text(
                        followerPct >= 1.0 && viewPct >= 1.0 ? 'Status: Unlocked! Active earning enabled 🎉' : 'Status: Complete milestones to unlock video ad revenue',
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.pinkAccent.withValues(alpha: 0.4))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Legacy Royalty Club (20K Followers)', style: TextStyle(color: Colors.pinkAccent, fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 6),
                      Text('Active Followers: $_followersCount / 20,000', style: const TextStyle(color: Colors.white, fontSize: 13)),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: legacyPct, color: Colors.amberAccent, backgroundColor: Colors.white12),
                      const SizedBox(height: 6),
                      const Text('Long-term creator royalty pool for verified 20K+ creators.', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white24)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('Total Available Balance:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('\$${totalWithdrawable.toStringAsFixed(2)}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                      ]),
                      const SizedBox(height: 6),
                      Text('Payout Account: $_payoutMethod ${_payoutAccount.isNotEmpty ? "($_payoutAccount)" : ""}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF00F2EA))),
                            onPressed: () => _openPayoutSetupDialog(setModalState),
                            icon: const Icon(Icons.account_balance_wallet, color: Color(0xFF00F2EA), size: 18),
                            label: const Text('Setup Payout', style: TextStyle(color: Color(0xFF00F2EA), fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
                            onPressed: () {
                              if (_payoutAccount.isEmpty) {
                                _openPayoutSetupDialog(setModalState);
                                return;
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(totalWithdrawable >= 10.0 ? 'Withdrawal request of \$${totalWithdrawable.toStringAsFixed(2)} submitted!' : 'Minimum withdrawal is \$10.00 (Current: \$${totalWithdrawable.toStringAsFixed(2)})')),
                              );
                            },
                            icon: const Icon(Icons.payments_outlined, color: Colors.white, size: 18),
                            label: const Text('Withdraw', style: TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  void _openChangePasswordDialog() {
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Change Password', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Enter new password (min 6 chars)',
            hintStyle: TextStyle(color: Colors.white38),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
            onPressed: () async {
              final newPass = passCtrl.text.trim();
              if (newPass.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters')));
                return;
              }
              if (_supabase.auth.currentUser == null) {
                Navigator.pop(ctx);
                _openAuthSheet();
                return;
              }
              try {
                await _supabase.auth.updateUser(UserAttributes(password: newPass));
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated successfully ✅')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text('Update', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _openPrivacyPolicySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161616),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.72,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: Text('Privacy Policy & Terms', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
              const Divider(color: Colors.white12),
              const Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    'NB Tok Global Privacy Policy\n\n'
                    '1. Data Collection: We collect only essential account details (username, profile photo, uploaded videos/photos, and engagement interactions) to operate NB Tok Global.\n\n'
                    '2. Media & Cloud Storage: Uploaded media is securely stored via encrypted cloud storage. You may delete your posts or account at any time.\n\n'
                    '3. User Safety & Moderation: Users can block accounts, report inappropriate content, and control comment/duet permissions.\n\n'
                    '4. Creator Programs: Eligible creators can track Followers Balance, Content Monetization Balance, Gift Balance, and Subscription Balance inside Creator Tools.\n\n'
                    '5. Contact & Support: Use the Feedback section in Settings for any privacy or data deletion requests.',
                    style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Delete Account Permanently?', style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('All your profile data, drafts, and saved settings will be permanently erased. This cannot be undone.', style: TextStyle(color: Colors.white70, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              try {
                await _supabase.auth.signOut();
              } catch (_) {}
              if (mounted) {
                Navigator.pop(ctx);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account data deleted and signed out.')));
              }
            },
            child: const Text('Delete Forever', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _unblockUser(Map<String, dynamic> user) async {
    final targetId = user['id'].toString();
    final targetName = user['username'].toString();
    try {
      final prefs = await SharedPreferences.getInstance();
      final localBlocked = prefs.getStringList('blocked_users') ?? [];
      localBlocked.remove(targetId);
      localBlocked.remove(targetName);
      await prefs.setStringList('blocked_users', localBlocked);

      final currentUser = _supabase.auth.currentUser;
      if (currentUser != null) {
        try {
          await _supabase
              .from('blocked_users')
              .delete()
              .eq('blocker_id', currentUser.id)
              .eq('blocked_id', targetId);
        } catch (_) {}
      }

      if (mounted) {
        setState(() => _blockedUsers.removeWhere((u) => u['id'] == targetId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unblocked @$targetName'), backgroundColor: Colors.green.shade700),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not unblock user. Please try again.'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _openBlockedListSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161616),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('Blocked Accounts', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  Expanded(
                    child: _isLoadingBlocks
                        ? const Center(child: TikTokProSpinner())
                        : _blockedUsers.isEmpty
                            ? const Center(child: Text('No blocked accounts', style: TextStyle(color: Colors.white54)))
                            : ListView.builder(
                                itemCount: _blockedUsers.length,
                                itemBuilder: (context, index) {
                                  final user = _blockedUsers[index];
                                  final name = user['username'] ?? 'User';
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.white12,
                                      child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U', style: const TextStyle(color: Colors.white)),
                                    ),
                                    title: Text('@$name', style: const TextStyle(color: Colors.white)),
                                    trailing: ElevatedButton(
                                      onPressed: () async {
                                        await _unblockUser(user);
                                        setModalState(() {});
                                      },
                                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050), foregroundColor: Colors.white),
                                      child: const Text('Unblock', style: TextStyle(fontSize: 12)),
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openFeedbackDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Report a problem / Feedback', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Describe your issue or suggestion...',
            hintStyle: TextStyle(color: Colors.white38),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              try {
                await _supabase.from('feedback').insert({
                  'user_id': _supabase.auth.currentUser?.id ?? 'guest',
                  'message': text,
                });
              } catch (_) {}
              if (mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thank you! Your feedback has been sent.')));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
            child: const Text('Submit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    final userEmail = user?.email ?? 'Guest Creator (Tap to Sign In)';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Settings and privacy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _sectionHeader('ACCOUNT & PROFILE'),
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: Color(0xFFFF0050)),
            title: const Text('Edit Profile', style: TextStyle(color: Colors.white)),
            subtitle: Text('$_displayName ($_username)', style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: _openEditProfileSheet,
          ),
          ListTile(
            leading: const Icon(Icons.person_outline, color: Colors.white),
            title: const Text('Account & Sign In', style: TextStyle(color: Colors.white)),
            subtitle: Text(userEmail, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: _openAuthSheet,
          ),
          ListTile(
            leading: const Icon(Icons.lock_reset, color: Color(0xFF00F2EA)),
            title: const Text('Change Password', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Update your login password', style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: _openChangePasswordDialog,
          ),
          const Divider(color: Colors.white12),
          _sectionHeader('CREATOR TOOLS & WALLET'),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined, color: Colors.cyanAccent),
            title: const Text('Creator Monetization & Balances', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Followers, Content, Gift & Subscription Balances', style: TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: _openMonetizationSheet,
          ),
          const Divider(color: Colors.white12),
          _sectionHeader('PRIVACY & NOTIFICATIONS'),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined, color: Colors.white),
            title: const Text('Push Notifications', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Diamonds, comments, followers & messages', style: TextStyle(color: Colors.white54, fontSize: 12)),
            value: _pushNotifications,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _pushNotifications = val);
              _savePref('pref_push_notif', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.music_note_outlined, color: Colors.white),
            title: const Text('NB Tok Notification Tone', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Play custom chime on new alerts', style: TextStyle(color: Colors.white54, fontSize: 12)),
            value: _customSound,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _customSound = val);
              _savePref('pref_custom_sound', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.lock_outline, color: Colors.white),
            title: const Text('Private account', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Only approved followers can watch your videos', style: TextStyle(color: Colors.white54, fontSize: 12)),
            value: _isPrivateAccount,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _isPrivateAccount = val);
              _savePref('pref_private_account', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.comment_outlined, color: Colors.white),
            title: const Text('Allow comments', style: TextStyle(color: Colors.white)),
            value: _allowComments,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _allowComments = val);
              _savePref('pref_allow_comments', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.people_outline, color: Colors.white),
            title: const Text('Allow Duet', style: TextStyle(color: Colors.white)),
            value: _allowDuet,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _allowDuet = val);
              _savePref('pref_allow_duet', val);
            },
          ),
          ListTile(
            leading: const Icon(Icons.block_rounded, color: Colors.redAccent),
            title: const Text('Blocked accounts', style: TextStyle(color: Colors.white)),
            subtitle: Text('${_blockedUsers.length} blocked', style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: () async {
              await _loadSettingsAndBlocks();
              _openBlockedListSheet();
            },
          ),
          const Divider(color: Colors.white12),
          _sectionHeader('CONTENT & CACHE'),
          SwitchListTile(
            secondary: const Icon(Icons.data_saver_on_outlined, color: Colors.white),
            title: const Text('Data Saver', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Reduce mobile data usage when watching videos', style: TextStyle(color: Colors.white54, fontSize: 12)),
            value: _dataSaver,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _dataSaver = val);
              _savePref('pref_data_saver', val);
            },
          ),
          ListTile(
            leading: const Icon(Icons.language, color: Colors.white),
            title: const Text('App language', style: TextStyle(color: Colors.white)),
            subtitle: Text(_appLanguage, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: const Color(0xFF161616),
                builder: (ctx) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: ['English', 'नेपाली (Nepali)'].map((lang) => ListTile(
                    title: Text(lang, style: const TextStyle(color: Colors.white)),
                    trailing: _appLanguage == lang ? const Icon(Icons.check, color: Color(0xFFFF0050)) : null,
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('pref_language', lang);
                      if (mounted) {
                        setState(() => _appLanguage = lang);
                        Navigator.pop(ctx);
                      }
                    },
                  )).toList(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined, color: Colors.white),
            title: const Text('Free up space', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Clear preloaded video cache', style: TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: () {
              FastVideoCache.disposeAll();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video cache cleared successfully ✅')));
            },
          ),
          const Divider(color: Colors.white12),
          _sectionHeader('SUPPORT & LEGAL'),
          ListTile(
            leading: const Icon(Icons.feedback_outlined, color: Colors.white),
            title: const Text('Report a problem / Feedback', style: TextStyle(color: Colors.white)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: _openFeedbackDialog,
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined, color: Colors.white),
            title: const Text('Privacy Policy & Terms', style: TextStyle(color: Colors.white)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: _openPrivacyPolicySheet,
          ),
          if (user != null)
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.orangeAccent),
              title: const Text('Log Out', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
              onTap: () async {
                await _supabase.auth.signOut();
                if (mounted) {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Logged out successfully')));
                }
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: Colors.redAccent),
            title: const Text('Delete Account', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            subtitle: const Text('Permanently erase your account data', style: TextStyle(color: Colors.white38, fontSize: 12)),
            onTap: _confirmDeleteAccount,
          ),
          const ListTile(
            leading: Icon(Icons.info_outline, color: Colors.white54),
            title: Text('NB Tok Global', style: TextStyle(color: Colors.white70, fontSize: 14)),
            subtitle: Text('Version 1.0.0 • Global Creator Edition', style: TextStyle(color: Colors.white38, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Text(
        title,
        style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8),
      ),
    );
  }
}

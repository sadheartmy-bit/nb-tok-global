import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'go_live_stage.dart';
import 'settings_wallet_bridge.dart';
import 'settings_wallet_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _sb = Supabase.instance.client;
  double _liveGiftUsd = 0.0;
  double _contentBonusUsd = 0.0;
  bool _loading = true;

  int _views = 0;
  int _likes = 0;
  int _comments = 0;
  int _followers = 0;
  int _following = 0;
  int _videoCount = 0;
  bool _isVerified = false;
  bool _isVerifyExpired = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final uid = _sb.auth.currentUser?.id;
      double giftBal = 0.0, contentBal = 0.0;
      int v = 0, l = 0, c = 0, vCount = 0, realFollowers = 0;

      final posts = await _sb
          .from('posts')
          .select('views, likes, comments')
          .eq('user_name', '@nbtok_official');
      for (final r in (posts as List)) {
        vCount++;
        v += (r['views'] as num?)?.toInt() ?? 0;
        l += (r['likes'] as num?)?.toInt() ?? 0;
        c += (r['comments'] is List) ? (r['comments'] as List).length : 0;
      }

      if (uid != null) {
        try {
          final w = await _sb
              .from('wallets')
              .select('live_gift_balance, content_bonus_balance')
              .eq('user_id', uid)
              .maybeSingle();
          giftBal = (w?['live_gift_balance'] as num?)?.toDouble() ?? 0.0;
          contentBal = (w?['content_bonus_balance'] as num?)?.toDouble() ?? 0.0;
        } catch (_) {}

        try {
          final fRows = await _sb
              .from('follows')
              .select('follower_id')
              .eq('following_id', uid);
          realFollowers = (fRows as List).length;
        } catch (_) {}
      }

      final prefs = await SharedPreferences.getInstance();
      final fgCount = (prefs.getStringList('following_list') ?? []).length;
      final expMs = prefs.getInt('verify_expires_ms') ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      if (mounted) {
        setState(() {
          _liveGiftUsd = giftBal;
          _contentBonusUsd = contentBal;
          _views = v;
          _likes = l;
          _comments = c;
          _videoCount = vCount;
          _followers = realFollowers;
          _following = fgCount;
          _isVerified = expMs > 0 && nowMs <= expMs;
          _isVerifyExpired = expMs > 0 && nowMs > expMs;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  double get _followerCentUsd {
    final f = _followers;
    if (f < 10) return 0.0;
    double total = f.clamp(0, 1000) * 0.002;
    if (f > 1000) total += (f - 1000).clamp(0, 4000) * 0.003;
    if (f > 5000) total += (f - 5000).clamp(0, 15000) * 0.005;
    if (f > 20000) total += (f - 20000).clamp(0, 80000) * 0.008;
    if (f > 100000) total += (f - 100000) * 0.010;
    return total;
  }

  double get _myCombinedBalance =>
      _contentBonusUsd + _followerCentUsd + _liveGiftUsd;

  void _openAnalytics() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _CreatorAnalyticsPage(
          views: _views,
          likes: _likes,
          comments: _comments,
          followers: _followers,
          following: _following,
        ),
      ),
    );
  }

  void _openCriteria(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _CriteriaDetailPage(
          type: type,
          followers: _followers,
          views: _views,
          videoCount: _videoCount,
          contentUsd: _contentBonusUsd,
          followerUsd: _followerCentUsd,
          giftUsd: _liveGiftUsd,
        ),
      ),
    );
  }

  void _openWithdrawSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (_) => const NbCreatorWalletSheet(),
    ).then((_) => _loadAll());
  }

  @override
  Widget build(BuildContext context) {
    final canWithdraw = _myCombinedBalance >= 10.0;
    final followerUnlocked = _followers >= 10;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF161823),
        elevation: 0.5,
        title: Row(
          children: [
            const Text('Settings & Creator Studio',
                style: TextStyle(
                    color: Color(0xFF161823),
                    fontSize: 17,
                    fontWeight: FontWeight.bold)),
            if (_isVerified) ...[
              const SizedBox(width: 6),
              const Icon(Icons.verified_rounded,
                  color: Color(0xFF2563EB), size: 18),
            ],
          ],
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFFFE2C55),
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.workspace_premium_rounded,
                              color: Color(0xFFD97706), size: 20),
                          SizedBox(width: 6),
                          Text('MY BALANCE',
                              style: TextStyle(
                                  color: Color(0xFFB45309),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1)),
                        ],
                      ),
                      GestureDetector(
                        onTap: _loadAll,
                        child: const Icon(Icons.refresh_rounded,
                            color: Color(0xFFB45309), size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _loading
                        ? '...'
                        : 'USD ${_myCombinedBalance.toStringAsFixed(3)}',
                    style: const TextStyle(
                        color: Color(0xFF161823),
                        fontSize: 32,
                        fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Content: ${_contentBonusUsd.toStringAsFixed(2)} • Followers: ${_followerCentUsd.toStringAsFixed(3)} ${followerUnlocked ? "(🔓)" : "(🔒)"} • Gifts: ${_liveGiftUsd.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: Color(0xFF78350F),
                        fontSize: 11,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canWithdraw
                            ? const Color(0xFFFE2C55)
                            : const Color(0xFF161823),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _openWithdrawSheet,
                      icon: Icon(
                          canWithdraw
                              ? Icons.account_balance_wallet_rounded
                              : Icons.lock_outline_rounded,
                          color: Colors.white,
                          size: 18),
                      label: const Text(
                        'Withdraw / Payout Methods (Min USD 10.00)',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('CREATOR ANALYTICS & EARNINGS',
                style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8)),
            const SizedBox(height: 8),
            _menuCard(
              icon: Icons.bar_chart_rounded,
              iconBg: const Color(0xFFE0F2FE),
              iconColor: const Color(0xFF0284C7),
              title: 'Creator Dashboard & Analytics',
              subtitle: 'Views, Likes, Net Followers & Traffic Sources',
              onTap: _openAnalytics,
            ),
            _menuCard(
              icon: Icons.movie_creation_outlined,
              iconBg: const Color(0xFFFEF3C7),
              iconColor: const Color(0xFFD97706),
              title: 'Content Monetization',
              subtitle: '5 Criteria • Tap to view locks',
              amount: 'USD ${_contentBonusUsd.toStringAsFixed(2)}',
              onTap: () => _openCriteria('content'),
            ),
            _menuCard(
              icon: Icons.groups_rounded,
              iconBg: const Color(0xFFDCFCE7),
              iconColor: const Color(0xFF16A34A),
              title: 'Followers Balance',
              subtitle: followerUnlocked
                  ? 'Unlocked • Auto-earning per follower'
                  : 'Locked • Unlocks at 10 Followers',
              amount: 'USD ${_followerCentUsd.toStringAsFixed(3)}',
              onTap: () => _openCriteria('followers'),
            ),
            _menuCard(
              icon: Icons.card_giftcard_rounded,
              iconBg: const Color(0xFFFFE4E6),
              iconColor: const Color(0xFFFE2C55),
              title: 'LIVE Gifts Balance',
              subtitle: '5 Criteria • Tap to view locks',
              amount: 'USD ${_liveGiftUsd.toStringAsFixed(2)}',
              onTap: () => _openCriteria('gifts'),
            ),

            const SizedBox(height: 18),
            const Text('VERIFICATION & SUBSCRIPTIONS',
                style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8)),
            const SizedBox(height: 8),
            _menuCard(
              icon: Icons.verified_rounded,
              iconBg: const Color(0xFFDBEAFE),
              iconColor: const Color(0xFF2563EB),
              title: 'Blue Tick Verification',
              subtitle: _isVerifyExpired
                  ? '⚠️ Expired! Tap to Re-Verify Now'
                  : (_isVerified
                      ? '🔵 Verified Active • View Status'
                      : '1-Month / 1-Year Plans & Criteria'),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _VerificationAndSubPage(
                      isVerification: true,
                      followers: _followers,
                      views: _views,
                      videoCount: _videoCount,
                    ),
                  ),
                );
                _loadAll();
              },
            ),
            _menuCard(
              icon: Icons.workspace_premium_outlined,
              iconBg: const Color(0xFFF3E8FF),
              iconColor: const Color(0xFF7C3AED),
              title: 'Creator Subscription',
              subtitle: 'Fan tiers (\$2.99–\$14.99), Criteria & Perks',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => _VerificationAndSubPage(
                    isVerification: false,
                    followers: _followers,
                    views: _views,
                    videoCount: _videoCount,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('LIVE & ACCOUNT',
                style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8)),
            const SizedBox(height: 8),
            _menuCard(
              icon: Icons.live_tv_rounded,
              iconBg: const Color(0xFFFFE4E6),
              iconColor: const Color(0xFFFE2C55),
              title: 'Go Live Studio',
              subtitle: 'Start live video broadcast',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const GoLiveStageScreen())),
            ),
            
              
            _menuCard(
              icon: Icons.verified_user_outlined,
              iconBg: const Color(0xFFF3F4F6),
              iconColor: const Color(0xFF161823),
              title: 'LIVE Rules & Eligibility',
              subtitle: '18+ age verification & follower threshold',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const LiveRulesSettingsScreen())),
            ),
            _menuCard(
              icon: Icons.logout_rounded,
              iconBg: const Color(0xFFFEE2E2),
              iconColor: const Color(0xFFDC2626),
              title: 'Log Out',
              subtitle: 'Sign out from NB Tok Global',
              onTap: () async {
                await _sb.auth.signOut();
                if (mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    String? amount,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: iconBg,
          child: Icon(icon, color: iconColor, size: 21),
        ),
        title: Text(title,
            style: const TextStyle(
                color: Color(0xFF161823),
                fontWeight: FontWeight.w700,
                fontSize: 14)),
        subtitle: Text(subtitle,
            style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (amount != null)
              Text(amount,
                  style: const TextStyle(
                      color: Color(0xFF161823),
                      fontWeight: FontWeight.w800,
                      fontSize: 14)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF)),
          ],
        ),
      ),
    );
  }
}

class _CreatorAnalyticsPage extends StatelessWidget {
  final int views, likes, comments, followers, following;
  const _CreatorAnalyticsPage({
    required this.views,
    required this.likes,
    required this.comments,
    required this.followers,
    required this.following,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF161823),
        elevation: 0.5,
        title: const Text('Creator Analytics',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _stat('Video Views', '$views', '▲ Live Sync',
                  const Color(0xFF0284C7)),
              _stat('Total Likes', '$likes', '▲ Auto Count',
                  const Color(0xFFFE2C55)),
              _stat('Comments', '$comments', '▲ Active',
                  const Color(0xFFD97706)),
              _stat('Net Followers', '$followers', 'Following: $following',
                  const Color(0xFF16A34A)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TRAFFIC SOURCES',
                    style: TextStyle(
                        color: Color(0xFF161823),
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _bar('For You Feed', 0.74, '74%', const Color(0xFFFE2C55)),
                const SizedBox(height: 10),
                _bar('Following Tab', 0.16, '16%', const Color(0xFF0284C7)),
                const SizedBox(height: 10),
                _bar('Profile & Search', 0.10, '10%', const Color(0xFF16A34A)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String val, String sub, Color col) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
          Text(val,
              style: const TextStyle(
                  color: Color(0xFF161823),
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
          Text(sub,
              style: TextStyle(
                  color: col, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _bar(String title, double val, String pct, Color col) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style:
                    const TextStyle(color: Color(0xFF374151), fontSize: 12)),
            Text(pct,
                style: TextStyle(
                    color: col, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: val,
            minHeight: 7,
            backgroundColor: const Color(0xFFF3F4F6),
            valueColor: AlwaysStoppedAnimation<Color>(col),
          ),
        ),
      ],
    );
  }
}

class _CriteriaDetailPage extends StatelessWidget {
  final String type;
  final int followers, views, videoCount;
  final double contentUsd, followerUsd, giftUsd;
  const _CriteriaDetailPage({
    required this.type,
    required this.followers,
    required this.views,
    required this.videoCount,
    required this.contentUsd,
    required this.followerUsd,
    required this.giftUsd,
  });

  @override
  Widget build(BuildContext context) {
    final isContent = type == 'content';
    final isFollowers = type == 'followers';
    final title = isContent
        ? 'Content Monetization'
        : isFollowers
            ? 'Followers Balance'
            : 'LIVE Gifts Balance';
    final bal = isContent
        ? contentUsd
        : isFollowers
            ? followerUsd
            : giftUsd;
    final unlocked = isFollowers ? followers >= 10 : true;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF161823),
        elevation: 0.5,
        title: Text(title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: unlocked
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AVAILABLE NET BALANCE',
                    style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('\$${bal.toStringAsFixed(3)} USD',
                    style: const TextStyle(
                        color: Color(0xFF161823),
                        fontSize: 28,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('ELIGIBILITY & LOCK CRITERIA',
              style: TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (isContent) ...[
            _lockRow('1. Minimum 5,000 Followers', '$followers / 5,000',
                followers >= 5000),
            _lockRow('2. 1,50,000 Video Views (Last 60D)', '$views / 150,000',
                views >= 150000),
            _lockRow('3. Minimum 15 Original Public Videos',
                '$videoCount / 15', videoCount >= 15),
            _lockRow('4. 18+ Age & Zero Policy Violations', 'Verified', true),
                      _lockRow(
                '5. AdMob & Video RPM Revenue Share',
                followers >= 5000 && views >= 150000 ? 'Unlocked' : 'Locked',
                followers >= 5000 && views >= 150000),

                               ] else if (isFollowers) ...[
            _lockRow('10 – 1,000 Followers (0.2¢ / follower)',
                followers >= 10 ? 'Unlocked (\$0.002)' : '$followers / 10',
                followers >= 10),
            _lockRow('1,001 – 5,000 Followers (0.3¢ / follower)',
                followers > 1000 ? 'Unlocked (\$0.003)' : '$followers / 1,001',
                followers > 1000),
            _lockRow('5,001 – 20,000 Followers (0.5¢ / follower)',
                followers > 5000 ? 'Unlocked (\$0.005)' : '$followers / 5,001',
                followers > 5000),
            _lockRow('20,001 – 1,00,000 Followers (0.8¢ / follower)',
                followers > 20000 ? 'Unlocked (\$0.008)' : '$followers / 20,001',
                followers > 20000),
            _lockRow('1,00,000+ Followers (1.0¢ / follower + VIP)',
                followers > 100000 ? 'Unlocked (\$0.010)' : '$followers / 100,000',
                followers > 100000),
          ] else ...[
            _lockRow('1. Minimum 1,000 Followers for LIVE',
                followers >= 1000 ? 'Unlocked' : '$followers / 1,000',
                followers >= 1000),
            _lockRow('2. 18+ Age Verification Completed', 'Verified', true),
            _lockRow('3. Minimum 5 Public Original Videos',
                '$videoCount / 5', videoCount >= 5),
            _lockRow('4. Clean Account (Zero Policy Strikes)', 'Verified', true),
            _lockRow('5. Minimum Payout Threshold (\$10.00)',
                giftUsd >= 10 ? 'Unlocked' : 'Locked (<\$10)', giftUsd >= 10),
          ],
        ],
      ),
    );
  }

  Widget _lockRow(String label, String status, bool isUnlocked) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isUnlocked
                ? const Color(0xFF16A34A)
                : const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Icon(
            isUnlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
            color: isUnlocked
                ? const Color(0xFF16A34A)
                : const Color(0xFF9CA3AF),
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: Color(0xFF161823),
                      fontSize: 13,
                      fontWeight: FontWeight.w600))),
          Text(status,
              style: TextStyle(
                  color: isUnlocked
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF6B7280),
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}


class _VerificationAndSubPage extends StatefulWidget {
  final bool isVerification;
  final int followers, views, videoCount;
  const _VerificationAndSubPage({
    required this.isVerification,
    required this.followers,
    required this.views,
    required this.videoCount,
  });

  @override
  State<_VerificationAndSubPage> createState() =>
      _VerificationAndSubPageState();
}

class _VerificationAndSubPageState extends State<_VerificationAndSubPage> {
  String _planType = 'none';
  DateTime? _expiresAt;
  bool _subActive = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final expMs = prefs.getInt('verify_expires_ms') ?? 0;
    final pType = prefs.getString('verify_plan_type') ?? 'none';
    final subOn = prefs.getBool('creator_sub_enabled') ?? false;
    if (mounted) {
      setState(() {
        _planType = pType;
        _expiresAt =
            expMs > 0 ? DateTime.fromMillisecondsSinceEpoch(expMs) : null;
        _subActive = subOn;
      });
    }
  }

  Future<void> _activatePlan(String plan, int days) async {
    final prefs = await SharedPreferences.getInstance();
    final exp = DateTime.now().add(Duration(days: days));
    await prefs.setString('verify_plan_type', plan);
    await prefs.setInt('verify_expires_ms', exp.millisecondsSinceEpoch);
    await _loadStatus();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF2563EB),
        content: Text(
          'Blue Tick Verified ($plan)! Valid until ${exp.year}-${exp.month.toString().padLeft(2, '0')}-${exp.day.toString().padLeft(2, '0')}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hasHistory = _expiresAt != null;
    final isExpired = hasHistory && now.isAfter(_expiresAt!);
    final isActive = hasHistory && !isExpired;
    final daysLeft = isActive ? _expiresAt!.difference(now).inDays + 1 : 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF161823),
        elevation: 0.5,
        title: Text(
          widget.isVerification
              ? 'Blue Tick Verification'
              : 'Creator Subscription',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.isVerification) ...[
            if (isExpired)
              _banner(
                bg: const Color(0xFFFEE2E2),
                border: const Color(0xFFDC2626),
                icon: Icons.warning_amber_rounded,
                iconCol: const Color(0xFFDC2626),
                title: 'Verification Expired — Please Re-Verify Now!',
                body:
                    'Your $_planType Blue Tick period has ended. Renew below to restore your Verified Badge & benefits.',
              )
            else if (isActive && daysLeft <= 7)
              _banner(
                bg: const Color(0xFFFEF3C7),
                border: const Color(0xFFD97706),
                icon: Icons.schedule_rounded,
                iconCol: const Color(0xFFD97706),
                title: 'Renewal Reminder ($daysLeft Days Left)',
                body:
                    'Your $_planType verification will expire soon. Re-verify before expiry to keep your Blue Tick active.',
              )
            else if (isActive)
              _banner(
                bg: const Color(0xFFDBEAFE),
                border: const Color(0xFF2563EB),
                icon: Icons.verified_rounded,
                iconCol: const Color(0xFF2563EB),
                title: 'Blue Tick Verified Active ($_planType)',
                body:
                    'Your account is officially verified. $daysLeft days remaining until automatic renewal check.',
              ),
            const SizedBox(height: 12),
            const Text('VERIFICATION CRITERIA',
                style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _infoTile('1. 18+ Government ID / KYC Verified', 'Required'),
            _infoTile(
                '2. Minimum 1,000 Followers', '${widget.followers} / 1,000'),
            _infoTile('3. Minimum 10 Original Public Videos',
                '${widget.videoCount} / 10'),
            _infoTile('4. Clean Account (Zero Policy Strikes)', 'Verified'),
            const SizedBox(height: 14),
            const Text('VERIFIED MEMBER BENEFITS',
                style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _infoTile('Official Blue Tick Badge', 'Profile, Feed & Live'),
            _infoTile('2x For You Discovery Boost', 'Higher Video Reach'),
            _infoTile('12-Hour Fast Withdrawal', 'Priority Payout Queue'),
            _infoTile('Impersonation Protection', '24/7 Account Shield'),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _activatePlan('1-Month', 30),
                    child: Text(
                      isExpired ? 'Re-Verify 1M (\$4.99)' : '1 Month (\$4.99)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF161823),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _activatePlan('1-Year', 365),
                    child: Text(
                      isExpired ? 'Re-Verify 1Y (\$49.99)' : '1 Year (\$49.99)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            _banner(
              bg: _subActive
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFF3E8FF),
              border: _subActive
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF7C3AED),
              icon: Icons.workspace_premium_rounded,
              iconCol: _subActive
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF7C3AED),
              title: _subActive
                  ? 'Creator Subscriptions Active'
                  : 'Monetize Monthly Fan Subscriptions',
              body:
                  'Offer Silver (\$2.99), Gold (\$5.99), and VIP (\$14.99) monthly memberships to your loyal fans.',
            ),
            const SizedBox(height: 14),
            const Text('CREATOR SUBSCRIPTION CRITERIA',
                style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _infoTile(
                '1. Minimum 2,500 Followers', '${widget.followers} / 2,500'),
            _infoTile('2. 50,000 Video Views (Last 30D)',
                '${widget.views} / 50,000'),
            _infoTile(
                '3. Minimum 15 Original Videos', '${widget.videoCount} / 15'),
            const SizedBox(height: 14),
            const Text('SUBSCRIBER PERKS & BENEFITS',
                style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _infoTile('Exclusive Subscriber Crown Badge', 'Chat & Comments'),
            _infoTile('Subscribers-Only Live & Videos', 'Private Content'),
            _infoTile('Custom Emotes & Priority Reply', 'Live Highlight'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('creator_sub_enabled', !_subActive);
                  await _loadStatus();
                },
                child: Text(
                  _subActive
                      ? 'Disable Fan Subscriptions'
                      : 'Activate Creator Subscriptions',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _banner({
    required Color bg,
    required Color border,
    required IconData icon,
    required Color iconCol,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 1.3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconCol, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Color(0xFF161823),
                        fontSize: 14,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(body,
                    style: const TextStyle(
                        color: Color(0xFF374151), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(String label, String tag) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: Color(0xFF161823),
                      fontSize: 13,
                      fontWeight: FontWeight.w600))),
          Text(tag,
              style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

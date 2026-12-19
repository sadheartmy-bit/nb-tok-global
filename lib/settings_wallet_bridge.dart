import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NbCreatorWalletSnapshot {
  const NbCreatorWalletSnapshot({
    required this.giftBalanceUsd,
    required this.contentMonetizationUsd,
  });

  final double giftBalanceUsd;
  final double contentMonetizationUsd;

  double get totalUsd => giftBalanceUsd + contentMonetizationUsd;
}

class NbSettingsWalletBridge {
  NbSettingsWalletBridge({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<NbCreatorWalletSnapshot> loadWallet() async {
    final uid = currentUserId;
    if (uid == null) {
      return const NbCreatorWalletSnapshot(
        giftBalanceUsd: 0.0,
        contentMonetizationUsd: 0.0,
      );
    }

    final row = await _client
        .from('creator_wallets')
        .select('gift_balance_usd, content_monetization_usd')
        .eq('user_id', uid)
        .maybeSingle();

    if (row == null) {
      return const NbCreatorWalletSnapshot(
        giftBalanceUsd: 0.0,
        contentMonetizationUsd: 0.0,
      );
    }

    final gift = (row['gift_balance_usd'] as num?)?.toDouble() ?? 0.0;
    final content =
        (row['content_monetization_usd'] as num?)?.toDouble() ?? 0.0;

    return NbCreatorWalletSnapshot(
      giftBalanceUsd: gift,
      contentMonetizationUsd: content,
    );
  }

  Stream<NbCreatorWalletSnapshot> watchWallet() {
    final uid = currentUserId;
    if (uid == null) {
      return Stream<NbCreatorWalletSnapshot>.value(
        const NbCreatorWalletSnapshot(
          giftBalanceUsd: 0.0,
          contentMonetizationUsd: 0.0,
        ),
      );
    }

    return _client
        .from('creator_wallets')
        .stream(primaryKey: ['user_id'])
        .eq('user_id', uid)
        .map((rows) {
          if (rows.isEmpty) {
            return const NbCreatorWalletSnapshot(
              giftBalanceUsd: 0.0,
              contentMonetizationUsd: 0.0,
            );
          }
          final row = rows.first;
          final gift = (row['gift_balance_usd'] as num?)?.toDouble() ?? 0.0;
          final content =
              (row['content_monetization_usd'] as num?)?.toDouble() ?? 0.0;
          return NbCreatorWalletSnapshot(
            giftBalanceUsd: gift,
            contentMonetizationUsd: content,
          );
        });
  }

  Future<List<Map<String, dynamic>>> loadPayoutHistory() async {
    final uid = currentUserId;
    if (uid == null) return const <Map<String, dynamic>>[];

    final rows = await _client
        .from('creator_payout_requests')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(20);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> requestPayout({
    required String payoutMethod,
    required String payoutAccount,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw StateError('Please sign in before requesting a payout.');
    }
    final method = payoutMethod.trim().toLowerCase();
    final account = payoutAccount.trim();
    if (method.isEmpty || account.isEmpty) {
      throw ArgumentError('Please set your payout method and account first.');
    }

    final wallet = await loadWallet();
    if (wallet.totalUsd < 10.0) {
      throw StateError('Minimum \$10.00 balance is required to withdraw.');
    }

    await _client.rpc(
      'request_creator_wallet_payout',
      params: {
        'p_payout_method': method,
        'p_payout_account': account,
      },
    );
  }

  static void openLiveRules(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LiveRulesSettingsScreen(),
      ),
    );
  }
}

class LiveRulesSettingsScreen extends StatefulWidget {
  const LiveRulesSettingsScreen({super.key});

  @override
  State<LiveRulesSettingsScreen> createState() =>
      _LiveRulesSettingsScreenState();
}

class _LiveRulesSettingsScreenState extends State<LiveRulesSettingsScreen> {
  static const String _ownerEmail = 'sadheartmy@gmail.com';
  static const List<int> _thresholds = <int>[0, 100, 500, 1000];
  int _selectedFollowers = 1000;

  bool get _isOwner {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    return email.trim().toLowerCase() == _ownerEmail;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E0E12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E0E12),
        foregroundColor: Colors.white,
        title: const Text('LIVE Rules & Safety'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF16161A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Minimum Follower Requirement',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Standard requirement: $_selectedFollowers followers to host LIVE.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (_isOwner) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: _thresholds.map((value) {
                      return ChoiceChip(
                        label: Text('$value'),
                        selected: _selectedFollowers == value,
                        onSelected: (_) =>
                            setState(() => _selectedFollowers = value),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          const _RuleItem(
            title: '1. Age Restriction (18+ Only)',
            detail: 'Hosts and co-hosts must be at least 18 years old.',
          ),
          const _RuleItem(
            title: '2. Safe & Respectful Content',
            detail: 'No violence, hate speech, harassment, or illegal acts.',
          ),
          const _RuleItem(
            title: '3. Authentic Virtual Gifts',
            detail:
                'All gifts require verified payment; 30% creator / 70% platform split.',
          ),
          const _RuleItem(
            title: '4. Copyright Protection',
            detail: 'Stream only original audio, video, or licensed content.',
          ),
          const _RuleItem(
            title: '5. Account Integrity',
            detail:
                'Violations may suspend LIVE access or freeze fraudulent payouts.',
          ),
        ],
      ),
    );
  }
}

class _RuleItem extends StatelessWidget {
  const _RuleItem({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16161A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

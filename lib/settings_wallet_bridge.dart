import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'live_rules_settings.dart';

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

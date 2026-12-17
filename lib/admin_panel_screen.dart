import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminPanelScreen extends StatefulWidget {
  final String ownerEmail;

  const AdminPanelScreen({
    super.key,
    this.ownerEmail = 'sadheartmy@gmail.com',
  });

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final _client = Supabase.instance.client;
  bool _loading = true;
  String? _errorText;
  double _ownerTotal70 = 0;
  double _creatorTotal30 = 0;
  double _verificationTotal = 0;
  List<Map<String, dynamic>> _ledger = [];
  List<Map<String, dynamic>> _payouts = [];

  bool get _isOwner {
    final email = (_client.auth.currentUser?.email ?? '').trim().toLowerCase();
    return email.isNotEmpty && email == widget.ownerEmail.trim().toLowerCase();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!_isOwner) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final ledgerRows = await _client
          .from('admin_ledger')
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      final payoutRows = await _client
          .from('payout_requests')
          .select()
          .order('created_at', ascending: false)
          .limit(30);

      double o70 = 0;
      double c30 = 0;
      double ver = 0;
      for (final row in ledgerRows) {
        final src = (row['source_type'] ?? '').toString();
        final gross = (row['gross_amount'] as num?)?.toDouble() ?? 0;
        o70 += (row['owner_share_70'] as num?)?.toDouble() ?? 0;
        c30 += (row['creator_share_30'] as num?)?.toDouble() ?? 0;
        if (src.startsWith('verification')) {
          ver += gross;
        }
      }

      if (!mounted) return;
      setState(() {
        _ledger = List<Map<String, dynamic>>.from(ledgerRows);
        _payouts = List<Map<String, dynamic>>.from(payoutRows);
        _ownerTotal70 = o70;
        _creatorTotal30 = c30;
        _verificationTotal = ver;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Failed to load admin data: $e';
        _loading = false;
      });
    }
  }
  Widget _statCard(String label, double value, Color color) {
    return Card(
      child: ListTile(
        title: Text(label),
        trailing: Text(
          '\$${value.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Control')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Access restricted to the app owner (sadheartmy@gmail.com).',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Control Panel'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  if (_errorText != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _errorText!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  _statCard('Owner Share (70%)', _ownerTotal70, Colors.green),
                  _statCard('Creator Share (30%)', _creatorTotal30, Colors.blue),
                  _statCard(
                      'Verification Balance', _verificationTotal, Colors.amber),
                  const SizedBox(height: 14),
                  const Text(
                    'Recent Transactions (70% / 30%)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if (_ledger.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('No transactions recorded yet.'),
                    ),
                  ..._ledger.map((r) => ListTile(
                        dense: true,
                        title: Text((r['source_type'] ?? '').toString()),
                        subtitle: Text(
                          '70%: \$${r['owner_share_70']} | 30%: \$${r['creator_share_30']}',
                        ),
                        trailing: Text('\$${r['gross_amount']}'),
                      )),
                  const Divider(height: 24),
                  const Text(
                    'Payout Requests',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if (_payouts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('No payout requests yet.'),
                    ),
                  ..._payouts.map((p) => ListTile(
                        dense: true,
                        title: Text(
                            '${p['payout_method']} | ${p['account_id']}'),
                        subtitle: Text('Status: ${p['status']}'),
                        trailing: Text('\$${p['amount_usd']}'),
                      )),
                ],
              ),
            ),
    );
  }
}

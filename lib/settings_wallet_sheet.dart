import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'settings_wallet_bridge.dart';

class NbCreatorWalletSheet extends StatefulWidget {
  const NbCreatorWalletSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161616),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const NbCreatorWalletSheet(),
    );
  }

  @override
  State<NbCreatorWalletSheet> createState() => _NbCreatorWalletSheetState();
}

class _NbCreatorWalletSheetState extends State<NbCreatorWalletSheet> {
  final _bridge = NbSettingsWalletBridge();
  final _holderCtrl = TextEditingController();
  final _bankCtrl = TextEditingController();
  final _accountCtrl = TextEditingController();
  final _routingCtrl = TextEditingController();

  NbCreatorWalletSnapshot _wallet = const NbCreatorWalletSnapshot(
    giftBalanceUsd: 0.0,
    contentMonetizationUsd: 0.0,
  );
  List<Map<String, dynamic>> _history = const [];
  String _country = 'Global / International';
  String _method = 'swift_bank';
  bool _loading = true;
  bool _submitting = false;

  static const Map<String, String> _isoToCountry = {
    'NP': 'Nepal',
    'IN': 'India',
    'US': 'United States',
    'GB': 'United Kingdom',
    'AU': 'Australia',
    'CA': 'Canada',
    'SA': 'Saudi Arabia',
    'QA': 'Qatar',
    'KW': 'Kuwait',
    'OM': 'Oman',
    'BH': 'Bahrain',
    'AE': 'Gulf / IBAN Region',
    'MY': 'Malaysia',
    'KR': 'South Korea',
    'JP': 'Japan',
    'DE': 'Germany',
    'FR': 'France',
  };

  static const List<String> _countries = [
    'Global / International',
    'Nepal',
    'India',
    'United States',
    'United Kingdom',
    'Australia',
    'Canada',
    'Saudi Arabia',
    'Qatar',
    'Kuwait',
    'Oman',
    'Bahrain',
    'Gulf / IBAN Region',
    'Malaysia',
    'South Korea',
    'Japan',
    'Germany',
    'France',
  ];

  String _detectDeviceCountry() {
    final code =
        (ui.PlatformDispatcher.instance.locale.countryCode ?? '').toUpperCase();
    return _isoToCountry[code] ?? 'Global / International';
  }

  List<Map<String, String>> _methodsForCountry(String country) {
    if (country == 'Nepal') {
      return const [
        {'id': 'esewa', 'label': 'eSewa'},
        {'id': 'khalti', 'label': 'Khalti'},
        {'id': 'mobile_banking', 'label': 'Mobile Banking'},
        {'id': 'bank_account', 'label': 'Bank Account'},
        {'id': 'card', 'label': 'Visa / Debit Card'},
      ];
    }
    if (country == 'India') {
      return const [
        {'id': 'upi', 'label': 'UPI ID'},
        {'id': 'bank_ifsc', 'label': 'Bank Account (IFSC)'},
        {'id': 'card', 'label': 'Visa / Debit Card'},
        {'id': 'paypal', 'label': 'PayPal'},
      ];
    }
    if (country == 'Saudi Arabia' ||
        country == 'Qatar' ||
        country == 'Kuwait' ||
        country == 'Oman' ||
        country == 'Bahrain' ||
        country == 'Gulf / IBAN Region' ||
        country == 'Germany' ||
        country == 'France' ||
        country == 'United Kingdom') {
      return const [
        {'id': 'iban_bank', 'label': 'Bank Account (IBAN)'},
        {'id': 'card', 'label': 'Visa / Mastercard'},
        {'id': 'paypal', 'label': 'PayPal'},
      ];
    }
    return const [
      {'id': 'swift_bank', 'label': 'Bank Account (SWIFT/IBAN)'},
      {'id': 'card', 'label': 'Visa / Mastercard'},
      {'id': 'paypal', 'label': 'PayPal'},
      {'id': 'payoneer', 'label': 'Payoneer'},
    ];
  }
  bool get _needsBankName =>
      _method == 'mobile_banking' ||
      _method == 'bank_account' ||
      _method == 'bank_ifsc' ||
      _method == 'iban_bank' ||
      _method == 'swift_bank' ||
      _method == 'card';

  bool get _needsRoutingCode =>
      _method == 'bank_ifsc' || _method == 'swift_bank';

  bool get _isLocalFastMethod =>
      _method == 'esewa' ||
      _method == 'khalti' ||
      _method == 'upi' ||
      _method == 'mobile_banking';

  String get _estimatedArrivalText => _isLocalFastMethod
      ? '2–3 business days'
      : '3–5 business days';

  String get _methodDisplayLabel {
    final found = _methodsForCountry(_country)
        .where((m) => m['id'] == _method)
        .map((m) => m['label']!)
        .toList();
    return found.isNotEmpty ? found.first : _method.toUpperCase();
  }

  String get _accountLabel {
    switch (_method) {
      case 'esewa':
        return 'eSewa Mobile Number';
      case 'khalti':
        return 'Khalti Mobile Number';
      case 'mobile_banking':
        return 'Mobile Banking Number / Account';
      case 'upi':
        return 'UPI ID (example@upi)';
      case 'iban_bank':
        return 'IBAN Number';
      case 'swift_bank':
        return 'Account Number or IBAN';
      case 'card':
        return 'Card Number (Visa / Mastercard)';
      case 'paypal':
        return 'PayPal Email Address';
      case 'payoneer':
        return 'Payoneer Email Address';
      default:
        return 'Bank Account Number';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _holderCtrl.dispose();
    _bankCtrl.dispose();
    _accountCtrl.dispose();
    _routingCtrl.dispose();
    super.dispose();
  }

  void _onCountryChanged(String nextCountry) {
    final available = _methodsForCountry(nextCountry);
    setState(() {
      _country = nextCountry;
      if (!available.any((m) => m['id'] == _method)) {
        _method = available.first['id']!;
      }
    });
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final detected = _detectDeviceCountry();
      final savedCountry = prefs.getString('payout_country') ?? detected;
      final validCountry =
          _countries.contains(savedCountry) ? savedCountry : detected;
      final methods = _methodsForCountry(validCountry);
      final savedMethod =
          prefs.getString('payout_method') ?? methods.first['id']!;
      final snap = await _bridge.loadWallet();
      final historyRows = await _bridge.loadPayoutHistory();
      if (!mounted) return;
      setState(() {
        _country = validCountry;
        _method = methods.any((m) => m['id'] == savedMethod)
            ? savedMethod
            : methods.first['id']!;
        _holderCtrl.text = prefs.getString('payout_holder') ?? '';
        _bankCtrl.text = prefs.getString('payout_bank') ?? '';
        _accountCtrl.text = prefs.getString('payout_account') ?? '';
        _routingCtrl.text = prefs.getString('payout_routing') ?? '';
        _wallet = snap;
        _history = historyRows;
      });
    } catch (e) {
      if (mounted) _showNotice('Wallet load error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateInputs() {
    if (_wallet.totalUsd < 10.0) {
      return 'Minimum \$10.00 balance is required to withdraw.';
    }
    if (_holderCtrl.text.trim().length < 2) {
      return 'Enter the full account or card holder name.';
    }
    if (_needsBankName && _bankCtrl.text.trim().length < 2) {
      return 'Enter your bank or card issuer name.';
    }
    final rawAccount = _accountCtrl.text.trim();
    if (rawAccount.isEmpty) {
      return 'Enter your $_accountLabel.';
    }
    if (_method == 'paypal' || _method == 'payoneer') {
      if (!rawAccount.contains('@') || !rawAccount.contains('.')) {
        return 'Enter a valid email address.';
      }
    } else if (_method == 'upi') {
      if (!rawAccount.contains('@')) {
        return 'Enter a valid UPI ID (example@upi).';
      }
    } else if (_method == 'card') {
      final digits = rawAccount.replaceAll(RegExp(r'\s+|-'), '');
      if (digits.length < 12 || digits.length > 19) {
        return 'Enter a valid 12 to 19 digit card number.';
      }
    } else if (rawAccount.length < 6) {
      return 'Account or mobile number looks too short.';
    }
    if (_needsRoutingCode && _routingCtrl.text.trim().length < 4) {
      return _method == 'bank_ifsc'
          ? 'Enter a valid IFSC code.'
          : 'Enter a valid SWIFT / BIC code.';
    }
    return null;
  }
  String _buildTransactionId() {
    final now = DateTime.now().toUtc();
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final tail = (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
    return 'NBT-$y$m$d-$tail';
  }

  String _maskAccount(String raw) {
    final clean = raw.trim();
    if (clean.length <= 4) return clean;
    return '•••• ${clean.substring(clean.length - 4)}';
  }

  Future<bool> _showConfirmWithdrawalDialog(double amountUsd) async {
    final bankName = _bankCtrl.text.trim();
    final masked = _maskAccount(_accountCtrl.text);
    final destination = bankName.isNotEmpty
        ? '$_methodDisplayLabel ($bankName $masked)'
        : '$_methodDisplayLabel ($masked)';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Confirm Withdrawal',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _confirmRow('Withdrawal Amount', '\$${amountUsd.toStringAsFixed(2)}',
                valueColor: Colors.greenAccent, bold: true),
            const SizedBox(height: 8),
            _confirmRow('Sources', 'LIVE + Content + Bonus'),
            const SizedBox(height: 8),
            _confirmRow('Payout Method', destination),
            const SizedBox(height: 8),
            _confirmRow('Service Fee', '\$0.00 (Free)'),
            const SizedBox(height: 8),
            _confirmRow('Estimated Arrival', _estimatedArrivalText,
                valueColor: Colors.amberAccent, bold: true),
            const Divider(color: Colors.white12, height: 22),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.35)),
              ),
              child: Text(
                'Funds will arrive in your account within $_estimatedArrivalText after a 24-hour security review. Weekends and bank holidays are excluded.',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF0050),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Confirm to Withdraw',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Widget _confirmRow(String k, String v,
      {Color valueColor = Colors.white, bool bold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            v,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor,
              fontSize: 12,
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showSuccessReceiptDialog({
    required double amountUsd,
    required String txId,
    required String arrivalText,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 26,
              backgroundColor: Colors.greenAccent,
              child: Icon(Icons.check_rounded, color: Colors.black, size: 34),
            ),
            const SizedBox(height: 12),
            const Text(
              'Withdrawal Request Submitted',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '\$${amountUsd.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.greenAccent,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Estimated arrival: $arrivalText',
              style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
            ),
            const Divider(color: Colors.white12, height: 22),
            _timelineStep('1. Request Submitted', 'Completed just now', true),
            const SizedBox(height: 8),
            _timelineStep('2. Security Review & Processing', 'Takes up to 24 hours', false),
            const SizedBox(height: 8),
            _timelineStep('3. Funds Arrived in Account', 'Within $arrivalText', false),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                'Transaction ID: $txId',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.cyanAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF0050),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineStep(String title, String subtitle, bool active) {
    return Row(
      children: [
        Icon(
          active ? Icons.check_circle : Icons.radio_button_unchecked,
          color: active ? Colors.greenAccent : Colors.white38,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      color: active ? Colors.white : Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              Text(subtitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
        ),
      ],
    );
  }
   Future<void> _submitWithdraw() async {
    if (_submitting) return;
    final error = _validateInputs();
    if (error != null) {
      _showNotice(error);
      return;
    }

    final amountToWithdraw = _wallet.totalUsd;
    final arrivalWindow = _estimatedArrivalText;
    final ok = await _showConfirmWithdrawalDialog(amountToWithdraw);
    if (!ok || !mounted) return;

    final holder = _holderCtrl.text.trim();
    final bank = _bankCtrl.text.trim();
    final account = _accountCtrl.text.trim();
    final routing = _routingCtrl.text.trim();
    final txId = _buildTransactionId();

    final formattedAccount = [
      'TxID: $txId',
      'Country: $_country',
      'Holder: $holder',
      if (_needsBankName && bank.isNotEmpty) 'Bank: $bank',
      'Account: $account',
      if (_needsRoutingCode && routing.isNotEmpty) 'Code: $routing',
      'ETA: $arrivalWindow',
    ].join(' | ');

    setState(() => _submitting = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('payout_country', _country);
      await prefs.setString('payout_method', _method);
      await prefs.setString('payout_holder', holder);
      await prefs.setString('payout_bank', bank);
      await prefs.setString('payout_account', account);
      await prefs.setString('payout_routing', routing);

      await _bridge.requestPayout(
        payoutMethod: '${_country.toLowerCase()}_$_method',
        payoutAccount: formattedAccount,
      );
      await _loadData();
      if (mounted) {
        await _showSuccessReceiptDialog(
          amountUsd: amountToWithdraw,
          txId: txId,
          arrivalText: arrivalWindow,
        );
      }
    } catch (e) {
      if (mounted) _showNotice('Withdraw error: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showNotice(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _tile(String label, double usd, Color accent) {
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
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            '\$${usd.toStringAsFixed(2)}',
            style: TextStyle(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldStyle(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Colors.white24),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Color(0xFFFF0050)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    final methods = _methodsForCountry(_country);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, inset + 18),
      child: _loading
          ? const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Global Wallet & Withdraw',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: _loadData,
                        icon: const Icon(Icons.refresh, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _tile(
                          'Gift Balance (30%)',
                          _wallet.giftBalanceUsd,
                          Colors.amberAccent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _tile(
                          'Content & Bonus',
                          _wallet.contentMonetizationUsd,
                          Colors.cyanAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Total Unified Balance: \$${_wallet.totalUsd.toStringAsFixed(2)} (Min \$10.00)',
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.amberAccent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      'Payout Schedule: LIVE Gifts + Content + Bonus combine into one balance. After a 24h security review, payouts arrive in 2–3 business days (Local Wallet/Bank) or 3–5 business days (International Bank/Card).',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _country,
                    dropdownColor: const Color(0xFF1F1F24),
                    style: const TextStyle(color: Colors.white),
                    decoration: _fieldStyle('Country (Auto-Detected)'),
                    items: _countries
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(c),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) _onCountryChanged(v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: methods.map((m) {
                      final id = m['id']!;
                      return ChoiceChip(
                        label: Text(m['label']!),
                        selected: _method == id,
                        onSelected: (_) => setState(() => _method = id),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _holderCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _fieldStyle('Account / Card Holder Full Name'),
                  ),
                  if (_needsBankName) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _bankCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: _fieldStyle('Bank Name / Card Issuer'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: _accountCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _fieldStyle(_accountLabel),
                  ),
                  if (_needsRoutingCode) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _routingCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: _fieldStyle(
                        _method == 'bank_ifsc'
                            ? 'IFSC Code'
                            : 'SWIFT / BIC Code',
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF0050),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: _submitting ? null : _submitWithdraw,
                      child: Text(
                        _submitting
                            ? 'Submitting...'
                            : 'Withdraw (\$${_wallet.totalUsd.toStringAsFixed(2)})',
                        style: const TextStyle(
                          color: Colors.white,
 
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if (_history.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Recent Payout Requests (2–5 Business Days)',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                                         ..._history.take(5).map((row) {
                      final amt =
                          (row['amount_usd'] as num?)?.toDouble() ?? 0.0;
                      final status = (row['status'] ?? 'pending').toString();
                      final method = (row['payout_method'] ?? '').toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          'USD ${amt.toStringAsFixed(2)} • $method • ${status.toUpperCase()}',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
    );
  }
}
                   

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

  Future<void> _submitWithdraw() async {
    if (_submitting) return;
    final error = _validateInputs();
    if (error != null) {
      _showNotice(error);
      return;
    }

    final holder = _holderCtrl.text.trim();
    final bank = _bankCtrl.text.trim();
    final account = _accountCtrl.text.trim();
    final routing = _routingCtrl.text.trim();

    final formattedAccount = [
      'Country: $_country',
      'Holder: $holder',
      if (_needsBankName && bank.isNotEmpty) 'Bank: $bank',
      'Account: $account',
      if (_needsRoutingCode && routing.isNotEmpty) 'Code: $routing',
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
        _showNotice('Payout request submitted cleanly.');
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
                          'Content Balance',
                          _wallet.contentMonetizationUsd,
                          Colors.cyanAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Total Available: \$${_wallet.totalUsd.toStringAsFixed(2)} (Min \$10.00)',
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.w600,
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
                      ),
                    ),
                  ),
                  if (_history.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Recent Payout Requests',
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
                          '\$${amt.toStringAsFixed(2)} • $method • ${status.toUpperCase()}',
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

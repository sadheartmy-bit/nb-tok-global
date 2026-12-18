import 'package:flutter/material.dart';
import 'live_gift_catalog.dart';
import 'live_gift_payment_service.dart';

class NbLiveGiftSheet extends StatefulWidget {
  const NbLiveGiftSheet({
    super.key,
    required this.roomId,
    this.creatorUserId,
  });

  final String roomId;
  final String? creatorUserId;

  static Future<void> show(
    BuildContext context, {
    required String roomId,
    String? creatorUserId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141418),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => NbLiveGiftSheet(
        roomId: roomId,
        creatorUserId: creatorUserId,
      ),
    );
  }

  @override
  State<NbLiveGiftSheet> createState() => _NbLiveGiftSheetState();
}

class _NbLiveGiftSheetState extends State<NbLiveGiftSheet> {
  final _paymentService = NbLiveGiftPaymentService();
  final _referenceController = TextEditingController();

  NbLiveGiftItem _selectedGift = NbLiveGiftCatalog.items.first;
  String _provider = 'stripe';
  bool _sending = false;

  static const List<Map<String, String>> _providers = [
    {'id': 'stripe', 'label': 'Stripe'},
    {'id': 'khalti', 'label': 'Khalti'},
    {'id': 'esewa', 'label': 'eSewa'},
    {'id': 'razorpay', 'label': 'Razorpay'},
  ];

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _sendGift() async {
    if (_sending) return;
    final refId = _referenceController.text.trim();
    if (refId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter payment reference ID first.')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      await _paymentService.verifyAndSendLiveGift(
        roomId: widget.roomId,
        provider: _provider,
        referenceId: refId,
        amountUsd: _selectedGift.priceUsd,
        diamonds: _selectedGift.diamonds,
        creatorUserId: widget.creatorUserId,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sent ${_selectedGift.emoji} ${_selectedGift.name} '
            '(${_selectedGift.diamonds} Diamonds)',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gift failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 14, 14, bottomInset + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Send LIVE Gift',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 220,
            child: GridView.builder(
              itemCount: NbLiveGiftCatalog.items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (context, index) {
                final gift = NbLiveGiftCatalog.items[index];
                final active = gift.id == _selectedGift.id;
                return InkWell(
                  onTap: () => setState(() => _selectedGift = gift),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: active ? Colors.redAccent.withValues(alpha: 0.25) : Colors.white10,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: active ? Colors.redAccent : Colors.white12,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(gift.emoji, style: const TextStyle(fontSize: 22)),
                        const SizedBox(height: 3),
                        Text(
                          gift.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                        Text(
                          gift.formattedPrice,
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: _providers.map((p) {
              final id = p['id']!;
              return ChoiceChip(
                label: Text(p['label']!),
                selected: _provider == id,
                onSelected: (_) => setState(() => _provider = id),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _referenceController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Payment Reference ID',
              labelStyle: TextStyle(color: Colors.white70),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white24),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.redAccent),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: _sending ? null : _sendGift,
              child: Text(
                _sending
                    ? 'Verifying...'
                    : 'Send ${_selectedGift.name} (${_selectedGift.formattedPrice})',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

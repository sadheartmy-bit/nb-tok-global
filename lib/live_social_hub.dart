import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'live_social_tabs.dart';

class VipGiftItem {
  final String name;
  final double usd;
  final String icon;

  const VipGiftItem(this.name, this.usd, this.icon);
}

const List<VipGiftItem> kVipDollarGifts = [
  VipGiftItem('Spark Rose', 0.05, '🌹'),
  VipGiftItem('Sweet Chai', 0.10, '☕'),
  VipGiftItem('Golden Heart', 0.25, '💛'),
  VipGiftItem('Neon Star', 0.50, '🌟'),
  VipGiftItem('Music Beat', 1.00, '🎵'),
  VipGiftItem('Everest Flag', 2.00, '🏔️'),
  VipGiftItem('Fire Drum', 3.00, '🥁'),
  VipGiftItem('Royal Garland', 5.00, '💐'),
  VipGiftItem('Silver Mic', 8.00, '🎤'),
  VipGiftItem('VIP Sunglasses', 10.00, '🕶️'),
  VipGiftItem('Golden Eagle', 15.00, '🦅'),
  VipGiftItem('Luxury Watch', 20.00, '⌚'),
  VipGiftItem('Sports Bike', 30.00, '🏍️'),
  VipGiftItem('Diamond Ring', 50.00, '💍'),
  VipGiftItem('Private Chopper', 75.00, '🚁'),
  VipGiftItem('Super Car', 100.00, '🏎️'),
  VipGiftItem('Royal Palace', 150.00, '🏰'),
  VipGiftItem('NB Tok Crown', 200.00, '👑'),
];

class LiveSocialHubScreen extends StatefulWidget {
  final String hostUserId;
  final String hostName;

  const LiveSocialHubScreen({
    super.key,
    required this.hostUserId,
    this.hostName = '@creator',
  });

  @override
  State<LiveSocialHubScreen> createState() => _LiveSocialHubScreenState();
}

class _LiveSocialHubScreenState extends State<LiveSocialHubScreen> {
  final _client = Supabase.instance.client;
  int _liveViews = 1;
  int _diamonds = 0;
  final List<String> _guests = ['Host'];
  String _paymentMethod = 'wallet';

  Future<void> _sendDollarGift(VipGiftItem gift) async {
    try {
      final res = await _client.rpc(
        'send_gift_atomic',
        params: {
          'p_receiver_id': widget.hostUserId,
          'p_gift_name': gift.name,
          'p_amount_usd': gift.usd,
          'p_payment_method': _paymentMethod,
        },
      );
      if (res is Map && res['ok'] == true) {
        if (mounted) setState(() => _diamonds += 1);
        _toast('${gift.icon} Sent ${gift.name} (\$${gift.usd.toStringAsFixed(2)})');
      } else {
        final err = res is Map ? res['error'] : 'Gift transfer failed';
        _toast(err.toString());
      }
    } catch (e) {
      _toast('Gift error: $e');
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _addGuest() {
    if (_guests.length >= 4) {
      _toast('Maximum 3 guests allowed in Live Room.');
      return;
    }
    setState(() => _guests.add('Guest ${_guests.length}'));
  }

  void _openGiftSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SizedBox(
          height: 460,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '18 VIP Dollar Gifts (\$0.05 - \$200.00)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: ['wallet', 'eSewa', 'Khalti', 'Card']
                      .map((m) => ChoiceChip(
                            label: Text(m, style: const TextStyle(fontSize: 11)),
                            selected: _paymentMethod == m,
                            onSelected: (_) =>
                                setSheet(() => _paymentMethod = m),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.builder(
                    itemCount: kVipDollarGifts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.05,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemBuilder: (_, i) {
                      final g = kVipDollarGifts[i];
                      return InkWell(
                        onTap: () {
                          Navigator.pop(ctx);
                          _sendDollarGift(g);
                        },
                        child: Card(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(g.icon,
                                  style: const TextStyle(fontSize: 24)),
                              Text(g.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11)),
                              Text('\$${g.usd.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text('LIVE - ${widget.hostName}'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Live Room'),
              Tab(text: '24h Story'),
              Tab(text: 'Inbox & Chat'),
              Tab(text: 'Channel'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            GestureDetector(
              onDoubleTap: () => setState(() => _diamonds += 1),
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: Colors.pinkAccent, width: 3),
                        ),
                        child: const CircleAvatar(child: Icon(Icons.videocam)),
                      ),
                      const SizedBox(width: 12),
                      Text('Views: $_liveViews   Diamonds: $_diamonds',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.person_add),
                        onPressed: () {
                          setState(() => _liveViews += 1);
                          _addGuest();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: _guests.map((g) => Chip(label: Text(g))).toList(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Laugh SFX'),
                        onPressed: () => _toast('Played Laugh SFX'),
                      ),
                      ActionChip(
                        label: const Text('Clap SFX'),
                        onPressed: () => _toast('Played Clap SFX'),
                      ),
                      ActionChip(
                        label: const Text('Punchline SFX'),
                        onPressed: () => _toast('Played Punchline SFX'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: _openGiftSheet,
                    icon: const Icon(Icons.card_giftcard),
                    label: const Text('Send VIP Dollar Gift'),
                  ),
                ],
              ),
            ),
            const StoriesLiveTab(),
            InboxAndChatTab(peerUserId: widget.hostUserId),
            const PublicChannelTab(),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  Timer? _syncTimer;
  int _liveViews = 1;
  int _liveDiamonds = 0;
  int _diamondTapCount = 0;
  bool _showDiamondBurst = false;
  final List<String> _guests = ['Host'];
  List<Map<String, dynamic>> _topGifters = [];
  List<Map<String, dynamic>> _viewers = [];
  String _paymentMethod = 'wallet';

  String get _liveShareUrl =>
      Uri.https('nbtok.app', '/live/${widget.hostUserId}').toString();

  @override
  void initState() {
    super.initState();
    _recordViewer();
    _updateLiveStats(addView: 1);
    _refreshLists();
    _syncTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _updateLiveStats();
      _refreshLists();
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _recordViewer() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final tag = '@${(user.email ?? 'viewer').split('@').first}';
    try {
      final existing = await _client
          .from('live_viewers')
          .select('watch_count')
          .eq('host_id', widget.hostUserId)
          .eq('viewer_id', user.id)
          .maybeSingle();
      final nextCount = ((existing?['watch_count'] as num?)?.toInt() ?? 0) + 1;
      await _client.from('live_viewers').upsert({
        'host_id': widget.hostUserId,
        'viewer_id': user.id,
        'viewer_name': tag,
        'watch_count': nextCount,
        'last_seen': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> _refreshLists() async {
    try {
      final gifts = await _client
          .from('gift_transactions')
          .select('gift_name, amount_usd, sender_id')
          .eq('receiver_id', widget.hostUserId)
          .order('created_at', ascending: false)
          .limit(10);
      final viewers = await _client
          .from('live_viewers')
          .select('viewer_name, watch_count')
          .eq('host_id', widget.hostUserId)
          .order('last_seen', ascending: false)
          .limit(15);
      if (!mounted) return;
      setState(() {
        _topGifters = List<Map<String, dynamic>>.from(gifts);
        _viewers = List<Map<String, dynamic>>.from(viewers);
      });
    } catch (_) {}
  }

  Future<void> _updateLiveStats({int addView = 0, int addDiamond = 0}) async {
    try {
      final res = await _client.rpc(
        'increment_live_stats',
        params: {
          'p_host_id': widget.hostUserId,
          'p_add_view': addView,
          'p_add_diamond': addDiamond,
        },
      );
      if (mounted && res is Map) {
        setState(() {
          _liveViews = (res['viewer_count'] as num?)?.toInt() ?? _liveViews;
          _liveDiamonds =
              (res['diamond_count'] as num?)?.toInt() ?? _liveDiamonds;
        });
      }
    } catch (_) {
      if (mounted && (addView > 0 || addDiamond > 0)) {
        setState(() {
          _liveViews += addView;
          _liveDiamonds += addDiamond;
        });
      }
    }
  }

  void _triggerDoubleTapDiamond() {
    setState(() {
      _diamondTapCount += 1;
      _showDiamondBurst = true;
    });
    _updateLiveStats(addDiamond: 1);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showDiamondBurst = false);
    });
  }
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
        await _updateLiveStats(addDiamond: 1);
        await _refreshLists();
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

  void _shareToPlatform(String platform) {
    final msg = 'Watch ${widget.hostName} LIVE on NB Tok: $_liveShareUrl';
    Clipboard.setData(ClipboardData(text: msg));
    _toast('Copied for $platform: $_liveShareUrl');
  }

  void _openGiftSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SizedBox(
          height: 450,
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
                            onSelected: (_) => setSheet(() => _paymentMethod = m),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.builder(
                    itemCount: kVipDollarGifts.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                              Text(g.icon, style: const TextStyle(fontSize: 24)),
                              Text(
                                g.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11),
                              ),
                              Text(
                                '\$${g.usd.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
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
              onDoubleTap: _triggerDoubleTapDiamond,
              child: Stack(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(child: Icon(Icons.videocam)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Views: $_liveViews  |  Diamonds: $_liveDiamonds  |  Taps: $_diamondTapCount',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.diamond,
                                color: Colors.cyanAccent),
                            onPressed: _triggerDoubleTapDiamond,
                          ),
                          IconButton(
                            icon: const Icon(Icons.person_add),
                            onPressed: _addGuest,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: _guests.map((g) => Chip(label: Text(g))).toList(),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            label: const Text('Invite Friends'),
                            onPressed: () {
                              _addGuest();
                              _shareToPlatform('Invite');
                            },
                          ),
                          ActionChip(
                            label: const Text('WhatsApp'),
                            onPressed: () => _shareToPlatform('WhatsApp'),
                          ),
                          ActionChip(
                            label: const Text('Facebook'),
                            onPressed: () => _shareToPlatform('Facebook'),
                          ),
                          ActionChip(
                            label: const Text('TikTok'),
                            onPressed: () => _shareToPlatform('TikTok'),
                          ),
                          ActionChip(
                            label: const Text('Copy Link'),
                            onPressed: () => _shareToPlatform('Clipboard'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _openGiftSheet,
                        icon: const Icon(Icons.card_giftcard),
                        label: const Text('Send VIP Dollar Gift'),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Recent Gifts Sent',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ..._topGifters.map((g) => ListTile(
                            dense: true,
                            title: Text('${g['gift_name']} (\$${g['amount_usd']})'),
                            subtitle: Text('Sender: ${g['sender_id']}'),
                          )),
                      const SizedBox(height: 8),
                      const Text(
                        'Viewers List',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ..._viewers.map((v) => ListTile(
                            dense: true,
                            title: Text((v['viewer_name'] ?? '@viewer').toString()),
                            trailing: Text('${v['watch_count']}x'),
                          )),
                    ],
                  ),
                  if (_showDiamondBurst)
                    const Center(
                      child: Icon(
                        Icons.diamond,
                        color: Colors.cyanAccent,
                        size: 96,
                      ),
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

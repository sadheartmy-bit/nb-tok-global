import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NbLiveGuestPanel extends StatefulWidget {
  const NbLiveGuestPanel({
    super.key,
    required this.roomId,
  });

  final String roomId;

  static Future<void> show(
    BuildContext context, {
    required String roomId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141418),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => NbLiveGuestPanel(roomId: roomId),
    );
  }

  @override
  State<NbLiveGuestPanel> createState() => _NbLiveGuestPanelState();
}

class _NbLiveGuestPanelState extends State<NbLiveGuestPanel> {
  final SupabaseClient _client = Supabase.instance.client;
  bool _updating = false;

  Future<void> _respondInvite({
    required dynamic inviteId,
    required String decision,
  }) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await _client
          .from('live_invites')
          .update({'status': decision})
          .eq('id', inviteId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invite $decision')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invite update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = _client.auth.currentUser?.id;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 390,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Co-Host Invites',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _client
                      .from('live_invites')
                      .stream(primaryKey: ['id'])
                      .eq('room_id', widget.roomId),
                  builder: (context, snapshot) {
                    final rows = snapshot.data ?? const [];
                    if (rows.isEmpty) {
                      return const Center(
                        child: Text(
                          'No invites in this room yet.',
                          style: TextStyle(color: Colors.white60),
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final row = rows[index];
                        final receiver = row['receiver_id']?.toString() ?? '';
                        final status =
                            (row['status'] ?? 'pending').toString();
                        final canRespond =
                            myId != null && myId == receiver && status == 'pending';
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Guest: $receiver',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            'Status: $status',
                            style: const TextStyle(color: Colors.white60),
                          ),
                          trailing: canRespond
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextButton(
                                      onPressed: _updating
                                          ? null
                                          : () => _respondInvite(
                                                inviteId: row['id'],
                                                decision: 'accepted',
                                              ),
                                      child: const Text('Accept'),
                                    ),
                                    TextButton(
                                      onPressed: _updating
                                          ? null
                                          : () => _respondInvite(
                                                inviteId: row['id'],
                                                decision: 'declined',
                                              ),
                                      child: const Text('Decline'),
                                    ),
                                  ],
                                )
                              : null,
                        );
                      },
                    );
                  },
                ),
              ),
              const Divider(color: Colors.white24),
              const Text(
                'Active Viewers',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _client
                      .from('live_viewers')
                      .stream(primaryKey: ['room_id', 'user_id'])
                      .eq('room_id', widget.roomId),
                  builder: (context, snapshot) {
                    final viewers = snapshot.data ?? const [];
                    if (viewers.isEmpty) {
                      return const Center(
                        child: Text(
                          'Waiting for viewers to join.',
                          style: TextStyle(color: Colors.white60),
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: viewers.length,
                      itemBuilder: (context, index) {
                        final viewerId =
                            viewers[index]['user_id']?.toString() ?? 'Viewer';
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.person,
                            color: Colors.greenAccent,
                            size: 18,
                          ),
                          title: Text(
                            viewerId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

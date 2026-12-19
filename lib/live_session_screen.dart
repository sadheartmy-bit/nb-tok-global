import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'live_agora_service.dart';
import 'live_chat_like_overlay.dart';
import 'live_gift_sheet.dart';
import 'live_guest_panel.dart';
import 'live_room_controller.dart';

class NbLiveSessionScreen extends StatefulWidget {
  const NbLiveSessionScreen({
    super.key,
    required this.roomId,
    required this.isHost,
    this.creatorUserId,
    this.roomTitle = 'NB Tok LIVE',
  });

  final String roomId;
  final bool isHost;
  final String? creatorUserId;
  final String roomTitle;

  @override
  State<NbLiveSessionScreen> createState() => _NbLiveSessionScreenState();
}

class _NbLiveSessionScreenState extends State<NbLiveSessionScreen> {
  final _controller = NbLiveRoomController();
  final _engineController = NbLiveEngineController();
  final _client = Supabase.instance.client;

  bool _busy = false;
  bool _stageReady = false;
  bool _muted = false;
  String? _stageNotice;

  @override
  void initState() {
    super.initState();
    if (!widget.isHost) {
      _controller.joinAsViewer(widget.roomId);
    }
    _bootVideoStage();
  }

  Future<void> _bootVideoStage() async {
    try {
      await _engineController.openStage(
        channel: widget.roomId,
        broadcaster: widget.isHost,
      );
      if (mounted) {
        setState(() {
          _stageReady = true;
          _stageNotice = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _stageReady = false;
          _stageNotice = '$e';
        });
      }
    }
  }

  @override
  void dispose() {
    _engineController.closeStage();
    _engineController.guestUid.dispose();
    if (!widget.isHost) {
      _controller.leaveAsViewer(widget.roomId);
    }
    super.dispose();
  }

  Future<void> _flipCamera() async {
    await _engineController.flipLens();
    if (mounted) setState(() {});
  }

  Future<void> _toggleMic() async {
    final nextMuted = !_muted;
    await _engineController.toggleMic(nextMuted);
    if (mounted) setState(() => _muted = nextMuted);
  }

  Future<void> _closeLive() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _engineController.closeStage();
      if (widget.isHost) {
        await _controller.endRoom(widget.roomId);
      } else {
        await _controller.leaveAsViewer(widget.roomId);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openInviteDialog() async {
    final idController = TextEditingController();
    final receiverId = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A20),
        title: const Text(
          'Invite Co-Host',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: idController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'User ID',
            labelStyle: TextStyle(color: Colors.white70),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(idController.text.trim()),
            child: const Text('Send Invite'),
          ),
        ],
      ),
    );
    idController.dispose();
    if (receiverId == null || receiverId.isEmpty) return;

    try {
      await _controller.sendCoHostInvite(
        roomId: widget.roomId,
        receiverId: receiverId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Co-host invite sent')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invite error: $e')),
        );
      }
    }
  }

  Future<void> _shareRoom(int currentShares) async {
    try {
      await _controller.incrementShareCount(
        roomId: widget.roomId,
        currentShares: currentShares,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('LIVE share counted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share error: $e')),
        );
      }
    }
  }

  Widget _buildFullCameraLayer() {
    final rtc = _engineController.engine;
    if (!_stageReady || rtc == null) {
      return Container(
        color: Colors.black,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: Text(
          _stageNotice ?? 'Connecting camera & audio...',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      );
    }

    if (widget.isHost) {
      return AgoraVideoView(
        controller: VideoViewController(
          rtcEngine: rtc,
          canvas: const VideoCanvas(
            uid: 0,
            renderMode: RenderModeType.renderModeHidden,
            mirrorMode: VideoMirrorModeType.videoMirrorModeDisabled,
          ),
        ),
      );
    }

    return ValueListenableBuilder<int?>(
      valueListenable: _engineController.guestUid,
      builder: (context, remoteUid, _) {
        if (remoteUid == null) {
          return const Center(
            child: Text(
              'Waiting for host video...',
              style: TextStyle(color: Colors.white70),
            ),
          );
        }
        return AgoraVideoView(
          controller: VideoViewController.remote(
            rtcEngine: rtc,
            canvas: VideoCanvas(
              uid: remoteUid,
              renderMode: RenderModeType.renderModeHidden,
              mirrorMode: VideoMirrorModeType.videoMirrorModeDisabled,
            ),
            connection: RtcConnection(channelId: widget.roomId),
          ),
        );
      },
    );
  }

  Widget _buildVerifiedGiftBanner() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _client
          .from('verified_payments')
          .stream(primaryKey: ['id'])
          .eq('room_id', widget.roomId)
          .order('created_at', ascending: false)
          .limit(1),
      builder: (context, snapshot) {
        final rows = snapshot.data ?? const [];
        if (rows.isEmpty) return const SizedBox.shrink();
        final latest = rows.first;
        final usd = (latest['amount_usd'] as num?)?.toDouble() ?? 0.0;
        if (usd <= 0) return const SizedBox.shrink();
        final provider = (latest['provider'] ?? 'gift').toString().toUpperCase();

        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xCCFF0050), Color(0xCCFF8F00)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.card_giftcard, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                'Verified Gift: \$${usd.toStringAsFixed(2)} ($provider)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildFullCameraLayer(),
          SafeArea(
            child: StreamBuilder<Map<String, dynamic>?>(
              stream: _controller.watchRoom(widget.roomId),
              builder: (context, snapshot) {
                final room = snapshot.data;
                final viewers = (room?['viewer_count'] ?? 0) as num;
                final diamonds = (room?['diamond_count'] ?? 0) as num;
                final gifts = (room?['gift_count'] ?? 0) as num;
                final giftUsd = (room?['gift_total_usd'] ?? 0) as num;
                final shares = (room?['share_count'] ?? 0) as num;
                final likes = (room?['like_count'] ?? 0) as num;
                final title = (room?['title'] ?? widget.roomTitle).toString();
                final hostId =
                    widget.creatorUserId ?? room?['host_id']?.toString();

                return Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'LIVE',
                              style: TextStyle(
                                color: Colors.white,                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _busy ? null : _closeLive,
                            icon: const Icon(Icons.close, color: Colors.white),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _metricBadge('Viewers', '$viewers'),
                          _metricBadge('Diamonds', '$diamonds'),
                          _metricBadge('Gifts', '$gifts'),
                          _metricBadge(
                            'Gift USD',
                            '\$${giftUsd.toStringAsFixed(2)}',
                          ),
                          _metricBadge('Shares', '$shares'),
                        ],
                      ),
                      _buildVerifiedGiftBanner(),
                      const Spacer(),
                      NbLiveChatLikeOverlay(
                        roomId: widget.roomId,
                        likeCount: likes.toInt(),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          if (widget.isHost) ...[
                            ElevatedButton.icon(
                              onPressed: _stageReady ? _flipCamera : null,
                              icon: const Icon(Icons.cameraswitch, size: 18),
                              label: const Text('Flip'),
                            ),
                            ElevatedButton.icon(
                              onPressed: _stageReady ? _toggleMic : null,
                              icon: Icon(
                                _muted ? Icons.mic_off : Icons.mic,
                                size: 18,
                              ),
                              label: Text(_muted ? 'Unmute' : 'Mute'),
                            ),
                          ],
                          ElevatedButton.icon(
                            onPressed: () => NbLiveGiftSheet.show(
                              context,
                              roomId: widget.roomId,
                              creatorUserId: hostId,
                            ),
                            icon: const Icon(Icons.card_giftcard, size: 18),
                            label: const Text('Send Gift'),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => NbLiveGuestPanel.show(
                              context,
                              roomId: widget.roomId,
                            ),
                            icon: const Icon(Icons.groups, size: 18),
                            label: const Text('Guests'),
                          ),
                          ElevatedButton.icon(
                            onPressed: _openInviteDialog,
                            icon: const Icon(Icons.person_add, size: 18),
                            label: const Text('Invite'),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _shareRoom(shares.toInt()),
                            icon: const Icon(Icons.share, size: 18),
                            label: const Text('Share LIVE'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                            ),
                            onPressed: _busy ? null : _closeLive,
                            child: Text(widget.isHost ? 'End LIVE' : 'Leave'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricBadge(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}


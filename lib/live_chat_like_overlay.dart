import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NbLiveChatLikeOverlay extends StatefulWidget {
  const NbLiveChatLikeOverlay({
    super.key,
    required this.roomId,
    required this.likeCount,
  });

  final String roomId;
  final int likeCount;

  @override
  State<NbLiveChatLikeOverlay> createState() => _NbLiveChatLikeOverlayState();
}

class _NbLiveChatLikeOverlayState extends State<NbLiveChatLikeOverlay> {
  final _client = Supabase.instance.client;
  final _msgCtrl = TextEditingController();
  bool _sending = false;
  bool _liking = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _msgCtrl.text.trim();
    final user = _client.auth.currentUser;
    if (text.isEmpty || user == null || _sending) return;

    setState(() => _sending = true);
    _msgCtrl.clear();
    try {
      final name = (user.email ?? 'User').split('@').first;
      await _client.from('live_comments').insert({
        'room_id': widget.roomId,
        'user_id': user.id,
        'sender_name': name,
        'message': text,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Comment error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendRealLike() async {
    if (_client.auth.currentUser == null || _liking) return;
    setState(() => _liking = true);
    try {
      await _client.rpc(
        'increment_live_stats',
        params: {
          'p_room_id': widget.roomId,
          'p_viewers_delta': 0,
          'p_diamonds_delta': 0,
          'p_gifts_delta': 0,
          'p_gift_usd_delta': 0,
          'p_likes_delta': 1,
        },
      );
    } catch (_) {
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 150,
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _client
                .from('live_comments')
                .stream(primaryKey: ['id'])
                .eq('room_id', widget.roomId)
                .order('created_at', ascending: false)
                .limit(25),
            builder: (context, snapshot) {
              final rows = snapshot.data ?? const [];
              if (rows.isEmpty) {
                return const SizedBox.shrink();
              }
              return ListView.builder(
                reverse: true,
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final sender = (row['sender_name'] ?? 'Viewer').toString();
                  final msg = (row['message'] ?? '').toString();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '$sender: ',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          TextSpan(
                            text: msg,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _msgCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                onSubmitted: (_) => _sendComment(),
                decoration: InputDecoration(
                  hintText: 'Say something...',
                  hintStyle: const TextStyle(color: Colors.white60),
                  filled: true,
                  fillColor: Colors.black54,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _sending ? null : _sendComment,
              icon: const Icon(Icons.send, color: Colors.white),
            ),
            InkWell(
              onTap: _sendRealLike,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00E5FF), Color(0xFFFF0050)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.diamond_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.likeCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

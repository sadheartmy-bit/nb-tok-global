import 'package:supabase_flutter/supabase_flutter.dart';

class NbLiveRoomController {
  NbLiveRoomController({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<Map<String, dynamic>> createOrStartRoom({
    required String title,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw StateError('Please sign in before starting a LIVE room.');
    }
    final cleanTitle = title.trim().isEmpty ? 'NB Tok LIVE' : title.trim();
    final inserted = await _client
        .from('live_rooms')
        .insert({
          'host_id': uid,
          'title': cleanTitle,
          'is_live': true,
          'viewer_count': 1,
          'diamond_count': 0,
          'gift_count': 0,
          'gift_total_usd': 0,
          'share_count': 0,
        })
        .select()
        .single();
    return Map<String, dynamic>.from(inserted);
  }

  Future<void> endRoom(String roomId) async {
    await _client
        .from('live_rooms')
        .update({'is_live': false})
        .eq('id', roomId);
  }

  Stream<Map<String, dynamic>?> watchRoom(String roomId) {
    return _client
        .from('live_rooms')
        .stream(primaryKey: ['id'])
        .eq('id', roomId)
        .map((rows) => rows.isEmpty ? null : rows.first);
  }

  Future<void> joinAsViewer(String roomId) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client.from('live_viewers').upsert({
      'room_id': roomId,
      'user_id': uid,
    });
    await _client.rpc('increment_live_stats', params: {
      'p_room_id': roomId,
      'p_views_delta': 1,
      'p_diamonds_delta': 0,
    });
  }

  Future<void> leaveAsViewer(String roomId) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client
        .from('live_viewers')
        .delete()
        .eq('room_id', roomId)
        .eq('user_id', uid);
  }

  Future<void> sendCoHostInvite({
    required String roomId,
    required String receiverId,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw StateError('Please sign in to send LIVE invites.');
    }
    await _client.from('live_invites').insert({
      'room_id': roomId,
      'sender_id': uid,
      'receiver_id': receiverId.trim(),
    });
  }

  Future<void> addDiamonds({
    required String roomId,
    required int diamonds,
  }) async {
    if (diamonds <= 0) return;
    await _client.rpc('increment_live_stats', params: {
      'p_room_id': roomId,
      'p_views_delta': 0,
      'p_diamonds_delta': diamonds,
    });
  }

  Future<void> incrementShareCount({
    required String roomId,
    required int currentShares,
  }) async {
    await _client
        .from('live_rooms')
        .update({'share_count': currentShares + 1})
        .eq('id', roomId);
  }
}

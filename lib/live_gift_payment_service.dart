import 'package:supabase_flutter/supabase_flutter.dart';
import 'live_room_controller.dart';

class NbLiveGiftPaymentService {
  NbLiveGiftPaymentService({
    SupabaseClient? client,
    NbLiveRoomController? roomController,
  })  : _client = client ?? Supabase.instance.client,
        _roomController = roomController ?? NbLiveRoomController();

  final SupabaseClient _client;
  final NbLiveRoomController _roomController;

  static const String _edgeFunctionSlug = 'smart-service';

  Future<Map<String, dynamic>> verifyAndSendLiveGift({
    required String roomId,
    required String provider,
    required String referenceId,
    required double amountUsd,
    required int diamonds,
    String? creatorUserId,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('Please sign in before sending a LIVE gift.');
    }
    if (referenceId.trim().isEmpty) {
      throw ArgumentError('Payment reference ID is required.');
    }
    if (amountUsd <= 0 || diamonds <= 0) {
      throw ArgumentError('Gift amount and diamonds must be greater than zero.');
    }

    final response = await _client.functions.invoke(
      _edgeFunctionSlug,
      body: {
        'provider': provider.trim().toLowerCase(),
        'reference_id': referenceId.trim(),
        'purpose': 'gift_topup',
        'amount_usd': amountUsd,
        'duration_days': 0,
        'room_id': roomId,
        if (creatorUserId != null && creatorUserId.trim().isNotEmpty)
          'creator_user_id': creatorUserId.trim(),
      },
    );

    if (response.status < 200 || response.status >= 300) {
      throw StateError('Payment verification failed (${response.status}).');
    }

    final payload = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{'raw': response.data};

    if (payload['verified'] == false || payload['error'] != null) {
      final message = payload['error']?.toString() ?? 'Gift payment rejected.';
      throw StateError(message);
    }

    await _roomController.addDiamonds(
      roomId: roomId,
      diamonds: diamonds,
    );

    return payload;
  }
}

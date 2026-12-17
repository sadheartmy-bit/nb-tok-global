import 'package:supabase_flutter/supabase_flutter.dart';

class CreatorSettingsData {
  final String username;
  final String displayName;
  final String bio;
  final int followers;
  final int views;
  final int originalVideos;
  final double contentBalance;
  final double giftBalance;
  final double subscriptionBalance;
  final String appLanguage;
  final bool customToneEnabled;
  final bool twoFactorEnabled;
  final bool allowLiveInvites;
  final bool allowStoryReplies;
  final String blueTickStatus;

  const CreatorSettingsData({
    this.username = '@creator',
    this.displayName = 'NB Tok Creator',
    this.bio = '',
    this.followers = 12,
    this.views = 420,
    this.originalVideos = 3,
    this.contentBalance = 0.0,
    this.giftBalance = 0.45,
    this.subscriptionBalance = 0.0,
    this.appLanguage = 'English',
    this.customToneEnabled = true,
    this.twoFactorEnabled = false,
    this.allowLiveInvites = true,
    this.allowStoryReplies = true,
    this.blueTickStatus = 'none',
  });

  factory CreatorSettingsData.fromMap(Map<String, dynamic> map) {
    return CreatorSettingsData(
      username: (map['username'] ?? '@creator').toString(),
      displayName: (map['display_name'] ?? 'NB Tok Creator').toString(),
      bio: (map['bio'] ?? '').toString(),
      followers: (map['followers'] as num?)?.toInt() ?? 0,
      views: (map['views'] as num?)?.toInt() ?? 0,
      originalVideos: (map['original_videos'] as num?)?.toInt() ?? 0,
      contentBalance: (map['content_balance'] as num?)?.toDouble() ?? 0.0,
      giftBalance: (map['gift_balance'] as num?)?.toDouble() ?? 0.0,
      subscriptionBalance:
          (map['subscription_balance'] as num?)?.toDouble() ?? 0.0,
      appLanguage: (map['app_language'] ?? 'English').toString(),
      customToneEnabled: (map['custom_tone_enabled'] as bool?) ?? true,
      twoFactorEnabled: (map['two_factor_enabled'] as bool?) ?? false,
      allowLiveInvites: (map['allow_live_invites'] as bool?) ?? true,
      allowStoryReplies: (map['allow_story_replies'] as bool?) ?? true,
      blueTickStatus: (map['blue_tick_status'] ?? 'none').toString(),
    );
  }
}

class SupabaseSettingsSync {
  static SupabaseClient get _client => Supabase.instance.client;

  static Future<CreatorSettingsData> loadOrCreate() async {
    final user = _client.auth.currentUser;
    if (user == null) return const CreatorSettingsData();

    final row = await _client
        .from('creator_settings')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    if (row != null) {
      return CreatorSettingsData.fromMap(row);
    }

    final initial = {
      'user_id': user.id,
      'username': '@${(user.email ?? 'creator').split('@').first}',
    };
    final created = await _client
        .from('creator_settings')
        .insert(initial)
        .select()
        .single();
    return CreatorSettingsData.fromMap(created);
  }

  static Future<void> updateFields(Map<String, dynamic> fields) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('creator_settings').update({
      ...fields,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('user_id', user.id);
  }
}

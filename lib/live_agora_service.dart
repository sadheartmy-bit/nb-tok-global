import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NbLiveEngineController {
  NbLiveEngineController({
    this.appId = const String.fromEnvironment('AGORA_APP_ID'),
  });

  final String appId;
  RtcEngine? engine;
  final ValueNotifier<int?> guestUid = ValueNotifier<int?>(null);
  bool isFrontLens = true;
  bool isMuted = false;

  Future<String> _fetchFreshToken({
    required String channel,
    required bool broadcaster,
  }) async {
    final res = await Supabase.instance.client.functions.invoke(
      'agora-token',
      body: {
        'channelName': channel,
        'uid': 0,
        'isHost': broadcaster,
      },
    );
    final data = res.data;
    if (data is Map && data['ok'] == true && data['token'] is String) {
      final token = (data['token'] as String).trim();
      if (token.isNotEmpty) return token;
    }
    throw StateError('Failed to fetch Agora RTC token: $data');
  }

  Future<void> openStage({
    required String channel,
    required bool broadcaster,
  }) async {
    if (appId.trim().isEmpty) {
      throw StateError('Missing AGORA_APP_ID');
    }
    await closeStage();

    final freshToken = await _fetchFreshToken(
      channel: channel,
      broadcaster: broadcaster,
    );

    final rtc = createAgoraRtcEngine();
    await rtc.initialize(
      RtcEngineContext(
        appId: appId.trim(),
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );
    rtc.registerEventHandler(
      RtcEngineEventHandler(
        onUserJoined: (_, uid, __) {
          guestUid.value = uid;
        },
        onUserOffline: (_, uid, __) {
          if (guestUid.value == uid) {
            guestUid.value = null;
          }
        },
        onTokenPrivilegeWillExpire: (connection, _) async {
          try {
            final renewed = await _fetchFreshToken(
              channel: channel,
              broadcaster: broadcaster,
            );
            await rtc.renewToken(renewed);
          } catch (_) {}
        },
      ),
    );

    await rtc.enableVideo();
    await rtc.enableAudio();
    await rtc.setVideoEncoderConfiguration(
      const VideoEncoderConfiguration(
        dimensions: VideoDimensions(width: 720, height: 1280),
        frameRate: 30,
        orientationMode: OrientationMode.orientationModeFixedPortrait,
        mirrorMode: VideoMirrorModeType.videoMirrorModeDisabled,
      ),
    );
    await rtc.setLocalVideoMirrorMode(
      VideoMirrorModeType.videoMirrorModeDisabled,
    );
    await rtc.setAudioProfile(
      profile: AudioProfileType.audioProfileMusicHighQuality,
      scenario: AudioScenarioType.audioScenarioGameStreaming,
    );
    await rtc.setDefaultAudioRouteToSpeakerphone(true);
    await rtc.setEnableSpeakerphone(true);
    await rtc.setClientRole(
      role: broadcaster
          ? ClientRoleType.clientRoleBroadcaster
          : ClientRoleType.clientRoleAudience,
    );

    if (broadcaster) {
      await rtc.startPreview();
    }

    await rtc.joinChannel(
      token: freshToken,
      channelId: channel,
      uid: 0,
      options: ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: broadcaster
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        publishCameraTrack: broadcaster,
        publishMicrophoneTrack: broadcaster,
        autoSubscribeAudio: true,
        autoSubscribeVideo: true,
      ),
    );

    engine = rtc;
  }

  Future<void> flipLens() async {
    final rtc = engine;
    if (rtc == null) return;
    await rtc.switchCamera();
    isFrontLens = !isFrontLens;
    await rtc.setLocalVideoMirrorMode(
      VideoMirrorModeType.videoMirrorModeDisabled,
    );
  }

  Future<void> toggleMic(bool muted) async {
    final rtc = engine;
    if (rtc == null) return;
    isMuted = muted;
    await rtc.muteLocalAudioStream(muted);
  }

  Future<void> closeStage() async {
    final rtc = engine;
    engine = null;
    guestUid.value = null;
    if (rtc != null) {
      await rtc.stopPreview();
      await rtc.leaveChannel();
      await rtc.release();
    }
  }
}

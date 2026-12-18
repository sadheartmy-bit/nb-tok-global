import 'package:flutter/material.dart';
import 'go_live_stage.dart';

class LiveSocialHub extends StatelessWidget {
  const LiveSocialHub({
    super.key,
    this.followerCount = 0,
    this.hostUserId,
    this.hostName,
    this.hostHandle,
    this.roomId,
    this.isHost,
  });

  final int followerCount;
  final String? hostUserId;
  final String? hostName;
  final String? hostHandle;
  final String? roomId;
  final bool? isHost;

  @override
  Widget build(BuildContext context) {
    return GoLiveStageScreen(followerCount: followerCount);
  }
}

class LiveSocialHubScreen extends StatelessWidget {
  const LiveSocialHubScreen({
    super.key,
    this.followerCount = 0,
    this.hostUserId,
    this.hostName,
    this.hostHandle,
    this.roomId,
    this.isHost,
  });

  final int followerCount;
  final String? hostUserId;
  final String? hostName;
  final String? hostHandle;
  final String? roomId;
  final bool? isHost;

  @override
  Widget build(BuildContext context) {
    return GoLiveStageScreen(followerCount: followerCount);
  }
}

import 'package:flutter/material.dart';
import 'go_live_stage.dart';

class LiveSocialHub extends StatelessWidget {
  const LiveSocialHub({
    super.key,
    this.followerCount = 0,
  });

  final int followerCount;

  @override
  Widget build(BuildContext context) {
    return GoLiveStageScreen(followerCount: followerCount);
  }
}

class LiveSocialHubScreen extends StatelessWidget {
  const LiveSocialHubScreen({
    super.key,
    this.followerCount = 0,
  });

  final int followerCount;

  @override
  Widget build(BuildContext context) {
    return GoLiveStageScreen(followerCount: followerCount);
  }
}

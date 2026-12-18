import 'package:flutter/material.dart';

class CameraTextOverlayBadge extends StatelessWidget {
  const CameraTextOverlayBadge({
    super.key,
    required this.onTap,
    this.label = 'Aa',
  });

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
            ),
          ),
        ),
      ),
    );
  }
}

class FollowAvatarButton extends StatelessWidget {
  const FollowAvatarButton({
    super.key,
    required this.isFollowing,
    required this.onToggleFollow,
    this.avatarUrl = '',
    this.size = 48,
  });

  final bool isFollowing;
  final VoidCallback onToggleFollow;
  final String avatarUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + 10,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1F1F2B),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: avatarUrl.isNotEmpty
                ? Image.network(
                    avatarUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.person, color: Colors.white70),
                  )
                : const Icon(Icons.person, color: Colors.white70),
          ),
          Positioned(
            bottom: 0,
            child: GestureDetector(
              onTap: onToggleFollow,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isFollowing
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFFF2D55),
                  border: Border.all(color: Colors.black, width: 1.5),
                ),
                child: Icon(
                  isFollowing ? Icons.check : Icons.add,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SoftShadowCaption extends StatelessWidget {
  const SoftShadowCaption({
    super.key,
    required this.text,
    this.maxLines = 3,
    this.fontSize = 14,
  });

  final String text;
  final int maxLines;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: Colors.white,
        fontSize: fontSize,
        height: 1.35,
        fontWeight: FontWeight.w500,
        shadows: const [
          Shadow(
            color: Color(0xCC000000),
            offset: Offset(0, 1),
            blurRadius: 6,
          ),
          Shadow(
            color: Color(0x88000000),
            offset: Offset(0, 2),
            blurRadius: 12,
          ),
        ],
      ),
    );
  }
}

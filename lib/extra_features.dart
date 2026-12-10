import 'package:flutter/material.dart';

class FollowListScreen extends StatelessWidget {
  final String title;
  final List<String> users;
  final List<String> followingList;
  final Function(String) onToggleFollow;

  const FollowListScreen({
    super.key,
    required this.title,
    required this.users,
    required this.followingList,
    required this.onToggleFollow,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('$title (${users.length})', style: const TextStyle(color: Colors.white)),
      ),
      body: users.isEmpty
          ? const Center(child: Text('लिस्ट खाली छ', style: TextStyle(color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: users.length,
              itemBuilder: (_, i) {
                final u = users[i];
                final isFollowing = followingList.contains(u);
                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.pinkAccent,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  title: Text(u, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: const Text('NB Tok Global Creator', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  trailing: u == '@nbtok_official'
                      ? null
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isFollowing ? Colors.white24 : Colors.pinkAccent,
                          ),
                          onPressed: () {
                            onToggleFollow(u);
                            Navigator.pop(context);
                          },
                          child: Text(isFollowing ? 'Following' : 'Follow', style: const TextStyle(color: Colors.white)),
                        ),
                );
              },
            ),
    );
  }
}

class TemplatesSheet extends StatelessWidget {
  final Function(String song, String effect, String caption) onSelectTemplate;
  const TemplatesSheet({super.key, required this.onSelectTemplate});

  @override
  Widget build(BuildContext context) {
    final templates = [
      {'title': '🇳🇵 Nepal Vibes', 'song': 'Nepal Vibes Folk Mix 🎵', 'effect': 'Warm', 'caption': 'मेरो प्यारो नेपाल 🇳🇵🏔️ #NepalVibes #NBtok', 'color': Colors.redAccent},
      {'title': '🇦🇪 Dubai Night', 'song': 'Dubai Night Beat 🎶', 'effect': 'Cool', 'caption': 'Dubai Night Lights ✨🇦🇪 #DubaiNight #NBtok', 'color': Colors.blueAccent},
      {'title': '🎬 Retro Cinema', 'song': 'Classic Vintage Tune 🎻', 'effect': 'Vintage', 'caption': 'पुरानो यादहरू 🎞️ #Retro #NBtok', 'color': Colors.orangeAccent},
      {'title': '🖤 Sad / Emotional B&W', 'song': 'Emotional Piano 🎹', 'effect': 'B&W', 'caption': 'मनका कुराहरू 🖤 #Feelings #NBtok', 'color': Colors.grey},
      {'title': '🔥 Party / Viral Vivid', 'song': 'Trending Viral Mix 🔥', 'effect': 'Vivid', 'caption': 'Full Energy 🔥💃 #Trending #FYP', 'color': Colors.pinkAccent},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('रेडिमेड भिडियो टेम्प्लेट छान्नुहोस् ✨', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...templates.map((t) => Card(
                color: Colors.black54,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: t['color'] as Color,
                    child: const Icon(Icons.movie_filter, color: Colors.white),
                  ),
                  title: Text(t['title'] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text('${t['song']} • इफेक्ट: ${t['effect']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  trailing: const Icon(Icons.arrow_forward_ios, color: Colors.pinkAccent, size: 16),
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTemplate(t['song'] as String, t['effect'] as String, t['caption'] as String);
                  },
                ),
              )),
        ],
      ),
    );
  }
}

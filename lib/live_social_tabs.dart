import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StoriesLiveTab extends StatefulWidget {
  const StoriesLiveTab({super.key});

  @override
  State<StoriesLiveTab> createState() => _StoriesLiveTabState();
}

class _StoriesLiveTabState extends State<StoriesLiveTab> {
  final _client = Supabase.instance.client;
  final _urlCtrl = TextEditingController();
  bool _saving = false;

  Future<void> _postStory() async {
    final user = _client.auth.currentUser;
    final url = _urlCtrl.text.trim();
    if (user == null || url.isEmpty) return;
    setState(() => _saving = true);
    try {
      await _client.from('stories').insert({
        'user_id': user.id,
        'media_url': url,
        'expires_at':
            DateTime.now().toUtc().add(const Duration(hours: 24)).toIso8601String(),
      });
      _urlCtrl.clear();
      if (mounted) setState(() {});
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Cloudinary फोटो/भिडियो लिङ्क राख्नुहोस्',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _saving ? null : _postStory,
                child: const Text('Post'),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _client
                .from('stories')
                .select()
                .gt('expires_at', nowIso)
                .order('created_at', ascending: false),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snap.data!;
              if (items.isEmpty) {
                return const Center(child: Text('अहिले सक्रिय स्टोरी छैन।'));
              }
              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final s = items[i];
                  final viewers = (s['viewer_ids'] as List?)?.length ?? 0;
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.bolt)),
                    title: Text((s['media_url'] ?? '').toString(),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('हेर्नेहरू: $viewers • २४ घण्टे स्टोरी'),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class InboxAndChatTab extends StatefulWidget {
  final String peerUserId;
  const InboxAndChatTab({super.key, required this.peerUserId});

  @override
  State<InboxAndChatTab> createState() => _InboxAndChatTabState();
}

class _InboxAndChatTabState extends State<InboxAndChatTab> {
  final _client = Supabase.instance.client;
  final _msgCtrl = TextEditingController();

  Future<void> _sendMessage() async {
    final user = _client.auth.currentUser;
    final text = _msgCtrl.text.trim();
    if (user == null || text.isEmpty) return;
    await _client.from('direct_messages').insert({
      'sender_id': user.id,
      'receiver_id': widget.peerUserId,
      'body': text,
    });
    _msgCtrl.clear();
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      return const Center(child: Text('Inbox र च्याट चलाउन पहिले लगइन गर्नुहोस्।'));
    }
    return Column(
      children: [
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _client
                .from('notifications')
                .select()
                .eq('user_id', userId)
                .order('created_at', ascending: false)
                .limit(20),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final notes = snap.data!;
              return ListView.builder(
                itemCount: notes.length,
                itemBuilder: (_, i) => ListTile(
                  leading: const Icon(Icons.notifications_active),
                  title: Text((notes[i]['message'] ?? '').toString()),
                  subtitle: Text((notes[i]['kind'] ?? 'info').toString()),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  decoration: const InputDecoration(
                    hintText: 'साथीलाई सन्देश लेख्नुहोस्...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: _sendMessage,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PublicChannelTab extends StatefulWidget {
  const PublicChannelTab({super.key});

  @override
  State<PublicChannelTab> createState() => _PublicChannelTabState();
}

class _PublicChannelTabState extends State<PublicChannelTab> {
  final _client = Supabase.instance.client;
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();

  Future<void> _publishPost() async {
    final user = _client.auth.currentUser;
    final title = _titleCtrl.text.trim();
    final content = _bodyCtrl.text.trim();
    if (user == null || title.isEmpty || content.isEmpty) return;
    await _client.from('channel_posts').insert({
      'author_id': user.id,
      'channel_name': 'NB Tok Official',
      'title': title,
      'content': content,
    });
    _titleCtrl.clear();
    _bodyCtrl.clear();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'च्यानल लेख / सूचनाको शीर्षक',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _bodyCtrl,
                      decoration: const InputDecoration(
                        hintText: 'पूरा विवरण लेख्नुहोस्...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _publishPost,
                    child: const Text('Post'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _client
                .from('channel_posts')
                .select()
                .order('created_at', ascending: false),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final posts = snap.data!;
              return ListView.builder(
                itemCount: posts.length,
                itemBuilder: (_, i) {
                  final p = posts[i];
                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: ListTile(
                      title: Text((p['title'] ?? '').toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text((p['content'] ?? '').toString()),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

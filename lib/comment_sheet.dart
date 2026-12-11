import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class RichCommentSheet extends StatefulWidget {
  final List<String> comments;
  final Function(String newCommentEntry) onAddComment;

  const RichCommentSheet({
    super.key,
    required this.comments,
    required this.onAddComment,
  });

  @override
  State<RichCommentSheet> createState() => _RichCommentSheetState();
}

class _RichCommentSheetState extends State<RichCommentSheet> {
  final TextEditingController _tc = TextEditingController();
  String? _replyingTo;
  final List<String> _stickers = ['🔥', '💎', '😂', '😍', '👏', '🇳🇵', '🎉', '💯'];

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  void _sendTextOrSticker(String content) {
    if (content.trim().isEmpty) return;
    final prefix = _replyingTo != null ? '↪️ $_replyingTo: ' : '';
    final formatted = '@nbtok_official||$prefix${content.trim()}||';
    widget.onAddComment(formatted);
    setState(() {
      _tc.clear();
      _replyingTo = null;
    });
  }

  Future<void> _pickAndSendPhoto() async {
    final picker = ImagePicker();
    final XFile? img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (img != null) {
      final prefix = _replyingTo != null ? '↪️ $_replyingTo: ' : '';
      final formatted = '@nbtok_official||${prefix}📷 Photo||${img.path}';
      widget.onAddComment(formatted);
      setState(() => _replyingTo = null);
    }
  }

  Map<String, String> _parseComment(String raw) {
    if (raw.contains('||')) {
      final parts = raw.split('||');
      return {
        'user': parts[0].isEmpty ? '@nbtok_user' : parts[0],
        'text': parts.length > 1 ? parts[1] : '',
        'img': parts.length > 2 ? parts[2] : '',
      };
    }
    return {'user': '@nbtok_user', 'text': raw, 'img': ''};
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.65,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Column(
          children: [
            Text(
              'कमेन्टहरू (${widget.comments.length})',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const Divider(color: Colors.white12),
            Expanded(
              child: widget.comments.isEmpty
                  ? const Center(child: Text('पहिलो कमेन्ट गर्नुहोस् 💬', style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      itemCount: widget.comments.length,
                      itemBuilder: (_, i) {
                        final item = _parseComment(widget.comments[i]);
                        final user = item['user']!;
                        final text = item['text']!;
                        final imgPath = item['img']!;
                        final isBigSticker = _stickers.contains(text.trim());

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const CircleAvatar(
                                radius: 16,
                                backgroundColor: Colors.cyanAccent,
                                child: Icon(Icons.person, color: Colors.black, size: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(user, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 2),
                                    if (text.isNotEmpty)
                                      Text(
                                        text,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: isBigSticker ? 32 : 14,
                                        ),
                                      ),
                                    if (imgPath.isNotEmpty && File(imgPath).existsSync())
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Image.file(File(imgPath), width: 140, height: 140, fit: BoxFit.cover),
                                        ),
                                      ),
                                    GestureDetector(
                                      onTap: () => setState(() => _replyingTo = user),
                                      child: const Padding(
                                        padding: EdgeInsets.only(top: 4),
                                        child: Text('Reply', style: TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (_replyingTo != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                color: Colors.black54,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Replying to $_replyingTo...', style: const TextStyle(color: Colors.cyanAccent, fontSize: 12)),
                    GestureDetector(
                      onTap: () => setState(() => _replyingTo = null),
                      child: const Icon(Icons.close, color: Colors.grey, size: 16),
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _stickers.map((s) => GestureDetector(
                  onTap: () => _sendTextOrSticker(s),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(s, style: const TextStyle(fontSize: 26)),
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.photo_camera, color: Colors.cyanAccent),
                  onPressed: _pickAndSendPhoto,
                ),
                Expanded(
                  child: TextField(
                    controller: _tc,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: _replyingTo != null ? 'Reply लेख्नुहोस्...' : 'कमेन्ट लेख्नुहोस्...',
                      hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                      filled: true,
                      fillColor: Colors.black45,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send_rounded, color: Colors.pinkAccent),
                  onPressed: () => _sendTextOrSticker(_tc.text),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

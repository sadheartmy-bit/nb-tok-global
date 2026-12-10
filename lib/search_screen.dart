import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _users = [];
  List<dynamic> _songs = [];
  bool _isLoading = false;
  String _selectedTab = 'All';

  @override
  void initState() {
    super.initState();
    _loadTrendingDefault();
  }

  Future<void> _loadTrendingDefault() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _searchUsers(''),
      _searchGlobalSongs('Nepali Hindi Trending Songs'),
    ]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _searchUsers(String query) async {
    try {
      final response = query.trim().isEmpty
          ? await _supabase.from('profiles').select().limit(15)
          : await _supabase
              .from('profiles')
              .select()
              .or('username.ilike.%$query%,full_name.ilike.%$query%')
              .limit(20);

      if (mounted) {
        setState(() {
          _users = List<Map<String, dynamic>>.from(response);
        });
      }
    } catch (e) {
      debugPrint('User search error: $e');
    }
  }

  Future<void> _searchGlobalSongs(String query) async {
    final searchTerm = query.trim().isEmpty ? 'Trending Hits' : query.trim();
    final host = ['itunes', 'apple', 'com'].join('.');
    final url = Uri.https(host, '/search', {
      'term': searchTerm,
      'media': 'music',
      'limit': '25',
    });
    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (mounted) {
          setState(() {
            _songs = data['results'] ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint('Song search error: $e');
    }
  }

  void _onSearchChanged(String value) async {
    setState(() => _isLoading = true);
    await Future.wait([
      _searchUsers(value),
      _searchGlobalSongs(value),
    ]);
    if (mounted) setState(() => _isLoading = false);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        titleSpacing: 8,
        title: Container(
          height: 42,
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(25),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'नाम, @username वा जस्तोसुकै गीत खोज्नुहोस्...',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _loadTrendingDefault();
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: ['All', 'Users', 'Songs'].map((tab) {
              final active = _selectedTab == tab;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = tab),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: active ? Colors.pinkAccent : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Text(
                    tab == 'All' ? 'सबै (For You)' : (tab == 'Users' ? 'मानिसहरू' : 'गीतहरू 🎵'),
                    style: TextStyle(
                      color: active ? Colors.white : Colors.grey,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (_selectedTab != 'Songs' && _users.isNotEmpty) ...[
                        const Text('प्रयोगकर्ताहरू (People)',
                            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        ..._users.map((user) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: Colors.pinkAccent,
                                backgroundImage: user['avatar_url'] != null
                                    ? NetworkImage(user['avatar_url'])
                                    : null,
                                child: user['avatar_url'] == null
                                    ? const Icon(Icons.person, color: Colors.white)
                                    : null,
                              ),
                              title: Text(user['full_name'] ?? 'NB Tok User',
                                  style: const TextStyle(color: Colors.white)),
                              subtitle: Text('@${user['username'] ?? 'user'}',
                                  style: const TextStyle(color: Colors.grey)),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.pinkAccent,
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                                onPressed: () {},
                                child: const Text('हेर्नुहोस्', style: TextStyle(color: Colors.white)),
                              ),
                            )),
                        const SizedBox(height: 16),
                      ],
                      if (_selectedTab != 'Users' && _songs.isNotEmpty) ...[
                        const Text('ट्रेन्डिङ र खोजिएका गीतहरू 🎵',
                            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        ..._songs.map((song) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  song['artworkUrl100'] ?? '',
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.music_note, color: Colors.white, size: 40),
                                ),
                              ),
                              title: Text(song['trackName'] ?? 'Unknown Song',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white)),
                              subtitle: Text(song['artistName'] ?? 'Unknown Artist',
                                  maxLines: 1,
                                  style: const TextStyle(color: Colors.grey)),
                              trailing: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.pinkAccent),
                                ),
                                icon: const Icon(Icons.videocam, size: 16, color: Colors.pinkAccent),
                                label: const Text('Use', style: TextStyle(color: Colors.pinkAccent)),
                                onPressed: () {
                                  Navigator.pop(context, song);
                                },
                              ),
                            )),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
